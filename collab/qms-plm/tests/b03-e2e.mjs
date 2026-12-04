// B-03 관통 시험. 실 AX-PLM API(OIDC 모드, 임시 SQLite)와 PLM 연계를 켠 QMS API(4072)를 직접 띄워 DEC-QP-001 규칙을 확인한다.
// 개발·검증 PC 전용. 시험용 IdP(8082, realm axplm)는 이 스크립트 안에서만 산다. 실 Keycloak `svc-qms-plm` 시드(B-02)는 A-PC 보류(H-01/H-08).
// 전제: PostgreSQL(qms 스키마 적용)과 QMS용 Mock Keycloak(8081)이 떠 있고, QMS는 빌드돼 있다(dist/).
// 실행: QMS_DATABASE_URL=postgresql://... node collab/qms-plm/tests/b03-e2e.mjs
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import crypto from "node:crypto";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(here, "../../..");
const QMS_DIR = process.env.QMS_DIR ?? path.join(ROOT, "AX-Platform/platform/apps/qms");
const PLM_PY = process.env.PLM_PYTHON ?? path.join(ROOT, "AX-PLM/apps/api/.venv", process.platform === "win32" ? "Scripts/python.exe" : "bin/python");
const DB = process.env.QMS_DATABASE_URL;
if (!DB) { console.error("QMS_DATABASE_URL is required"); process.exit(2); }
const QMS_IDP = process.env.MOCK_IDP ?? "http://127.0.0.1:8081";
const SEED_PORT = 4042, PLM_PORT = 4043, IDP_PORT = 8082, QMS_PORT = 4072;
const PLM_ISSUER = `http://127.0.0.1:${IDP_PORT}/realms/axplm`;
const SVC = { id: "svc-qms-plm", secret: crypto.randomUUID() };
const API = `http://127.0.0.1:${QMS_PORT}/api/v1`;

const work = fs.mkdtempSync(path.join(os.tmpdir(), "b03-"));
const sqlite = `sqlite:///${path.join(work, "axplm.db").replaceAll("\\", "/")}`;
const children = [];
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
function start(cmd, args, env, cwd) {
  const child = spawn(cmd, args, { cwd, env: { ...process.env, ...env }, stdio: ["ignore", "ignore", "pipe"] });
  let err = ""; child.stderr.on("data", (c) => { err = (err + c).slice(-4000); });
  child.tail = () => err;
  children.push(child);
  return child;
}
async function waitUp(url, child) {
  for (let i = 0; i < 120; i++) {
    if (child.exitCode !== null) throw new Error(`process exited early: ${child.tail()}`);
    try { if ((await fetch(url)).ok) return; } catch { /* not yet */ }
    await sleep(500);
  }
  throw new Error(`timeout waiting for ${url}: ${child.tail()}`);
}
// Windows venv python.exe는 런처라 실제 서버가 자식 프로세스다. 트리째 종료한다.
const stop = async (child) => {
  if (child.exitCode !== null) return;
  const exited = new Promise((r) => child.once("exit", r));
  if (process.platform === "win32" && child.pid) spawn("taskkill", ["/pid", String(child.pid), "/T", "/F"], { stdio: "ignore" });
  else child.kill();
  await exited;
};
// PLM은 cwd의 .env를 읽으므로 임시 디렉터리에서 띄운다.
const plm = (port, env) => start(PLM_PY, ["-m", "uvicorn", "axplm.main:app", "--host", "127.0.0.1", "--port", String(port)], { AXPLM_DATABASE_URL: sqlite, ...env }, work);

let passed = 0;
async function step(label, fn) { await fn(); passed++; console.log(`  OK  ${label}`); }

try {
  // 1. 개발 모드 PLM으로 기준 데이터 시드(실 서비스 경로: 사업장·part·리비전·상태 전이).
  const seed = plm(SEED_PORT, { AXPLM_AUTH_MODE: "development", AXPLM_AUTO_CREATE_SCHEMA: "true" });
  await waitUp(`http://127.0.0.1:${SEED_PORT}/health`, seed);
  const admin = { "x-user-id": "b03-seeder", "x-roles": "admin", "content-type": "application/json" };
  const post = async (p, body, extra = {}) => {
    const r = await fetch(`http://127.0.0.1:${SEED_PORT}/api/v1/${p}`, { method: "POST", headers: { ...admin, ...extra }, body: JSON.stringify(body) });
    assert.ok(r.status < 300, `seed ${p}: ${r.status} ${await r.clone().text()}`);
    return r.json();
  };
  const run = Date.now().toString(36).toUpperCase();
  const siteA = await post("sites", { code: `B03A-${run}`, name: "QMS 회사 1000 사업장" });
  const siteB = await post("sites", { code: `B03B-${run}`, name: "타 회사 사업장" });
  const part = (no, name, site, project) => post("parts", { part_number: `${no}-${run}`, name, classification: "PCB", site_id: site?.id ?? null, project_id: project ?? null });
  const to = async (rev, ...states) => { for (const s of states) rev = await post(`revisions/${rev.id}/transitions`, { target_state: s, reason: "b03 seed" }, { "if-match": String(rev.version) }); return rev; };
  const rev = async (p, r, ...states) => { const created = await post(`parts/${p.id}/revisions`, { revision: r }); await sleep(20); return to(created, ...states); };
  const P = {
    active: await part("PCB-A100", "제어 보드 A100", siteA),
    obsolete: await part("PCB-OLD", "단종 보드", siteA),
    fresh: await part("PCB-NEW", "신규 보드", siteA),
    other: await part("PCB-OTHER", "타 사업장 보드", siteB),
    noSite: await part("PCB-NOSITE", "사업장 없는 보드", null),
    project: await part("PCB-PRJ", "프로젝트 보드", siteA, "PRJ-1"),
  };
  const REV = {
    superseded: await rev(P.active, "A", "Review", "Released", "Superseded"),
    obsolete: await rev(P.active, "B", "Review", "Released", "Obsolete"),
    released: await rev(P.active, "C", "Review", "Released"),
    otherPart: await rev(P.obsolete, "A", "Review", "Released", "Obsolete"),
  };
  await stop(seed);

  // 2. 시험용 IdP(client_credentials → RS256, aud axplm-api, site_ids=[사업장 A]).
  const { publicKey, privateKey } = crypto.generateKeyPairSync("rsa", { modulusLength: 2048 });
  const jwk = { ...publicKey.export({ format: "jwk" }), kid: "b03", alg: "RS256", use: "sig" };
  const b64 = (v) => Buffer.from(JSON.stringify(v)).toString("base64url");
  let issued = 0;
  const idp = http.createServer((req, res) => {
    let body = ""; req.on("data", (c) => { body += c; });
    req.on("end", () => {
      res.setHeader("content-type", "application/json");
      const base = "/realms/axplm/protocol/openid-connect";
      if (req.url === `${base}/certs`) return res.end(JSON.stringify({ keys: [jwk] }));
      if (req.url === `${base}/token` && req.method === "POST") {
        const f = new URLSearchParams(body);
        if (f.get("grant_type") !== "client_credentials" || f.get("client_id") !== SVC.id || f.get("client_secret") !== SVC.secret) { res.statusCode = 401; return res.end('{"error":"invalid_client"}'); }
        const now = Math.floor(Date.now() / 1000);
        const head = b64({ alg: "RS256", typ: "JWT", kid: "b03" });
        const claims = b64({ iss: PLM_ISSUER, aud: "axplm-api", azp: SVC.id, sub: `service-account-${SVC.id}`, iat: now, exp: now + 300, site_ids: [siteA.id], project_ids: [] });
        const sig = crypto.sign("RSA-SHA256", Buffer.from(`${head}.${claims}`), privateKey).toString("base64url");
        issued++;
        return res.end(JSON.stringify({ access_token: `${head}.${claims}.${sig}`, expires_in: 300, token_type: "Bearer" }));
      }
      res.statusCode = 404; res.end("{}");
    });
  });
  await new Promise((r) => idp.listen(IDP_PORT, "127.0.0.1", r));
  children.push({ exitCode: null, kill: () => idp.close(), once: (_, cb) => cb() });

  // 3. OIDC 모드 실 PLM API + PLM 연계 QMS API.
  let live = plm(PLM_PORT, { AXPLM_AUTH_MODE: "oidc", AXPLM_KEYCLOAK_ISSUER: PLM_ISSUER, AXPLM_KEYCLOAK_AUDIENCE: "axplm-api" });
  await waitUp(`http://127.0.0.1:${PLM_PORT}/health`, live);
  const qms = start(process.execPath, ["dist/main.js"], {
    PORT: String(QMS_PORT), DATABASE_URL: DB, AUTH_MODE: "oidc", OIDC_ISSUER: `${QMS_IDP.replace("127.0.0.1", "localhost")}/realms/ax-enterprise`, OIDC_ALLOWED_AZP: "ax-qms-web,ax-qms-api",
    PLM_API_BASE_URL: `http://127.0.0.1:${PLM_PORT}/api/v1`, PLM_TOKEN_URL: `${PLM_ISSUER}/protocol/openid-connect/token`, PLM_CLIENT_ID: SVC.id, PLM_CLIENT_SECRET: SVC.secret, PLM_SITE_IDS: `1000=${siteA.id}`,
  }, QMS_DIR);
  await waitUp(`${API}/health`, qms);

  const tokens = {};
  const token = async (user) => (tokens[user] ??= (await (await fetch(`${QMS_IDP}/__token?user=${user}`)).json()).access_token);
  const call = async (user, method, p, body) => {
    const headers = { authorization: `Bearer ${await token(user)}` };
    if (body) headers["content-type"] = "application/json";
    if (method !== "GET") headers["idempotency-key"] = crypto.randomUUID();
    const r = await fetch(`${API}/${p}`, { method, headers, body: body ? JSON.stringify(body) : undefined });
    return { status: r.status, body: (r.headers.get("content-type") ?? "").includes("json") ? await r.json() : await r.text() };
  };
  const ok = (r, label) => { assert.ok(r.status < 300, `${label}: HTTP ${r.status} ${JSON.stringify(r.body)}`); return r.body; };
  const expect = async (status, promise, label) => { const r = await promise; assert.equal(r.status, status, `${label}: ${JSON.stringify(r.body)}`); return r.body; };
  const detail = (b) => b.detail ?? JSON.stringify(b);
  const iso = () => new Date().toISOString();
  const complaint = (no, productId) => call("qms.engineer", "POST", "complaints", { complaintNo: `${no}-${run}`, customerCode: `CUST-${run}`, description: "B-03 관통", severity: "MINOR", receivedAt: iso(), ...(productId ? { productId } : {}) });
  const spec = (code, productRevisionId) => call("qms.engineer", "POST", "inspection-specifications", { code: `${code}-${run}`, revision: "A", inspectionType: "FINAL", productId: P.active.id, productRevisionId, effectiveFrom: iso(), characteristics: [{ code: "T1", name: "두께", valueType: "NUMERIC", required: false, lowerSpecLimit: "1", upperSpecLimit: "2" }] });

  await step("상세: part_number·name·최신 Released 리비전, 신규 NO_REVISION, 단종 OBSOLETE", async () => {
    const p = ok(await call("qms.viewer", "GET", `plm/products/${P.active.id}`), "active");
    assert.deepEqual([p.productCode, p.productName, p.status, p.currentRevisionId], [P.active.part_number, "제어 보드 A100", "RELEASED", REV.released.id]);
    assert.equal(ok(await call("qms.viewer", "GET", `plm/products/${P.fresh.id}`), "fresh").status, "NO_REVISION");
    assert.equal(ok(await call("qms.viewer", "GET", `plm/products/${P.obsolete.id}`), "obsolete").status, "OBSOLETE");
  });

  await step("사업장 격리: 타 사업장·사업장 없음 404, project part 404(R1 서비스 읽기 범위 대기)", async () => {
    for (const k of ["other", "noSite", "project"]) await expect(404, call("qms.viewer", "GET", `plm/products/${P[k].id}`), k);
  });

  await step("검색: PartMaster 실 검색, 사업장 A만, 2자 미만 400", async () => {
    const found = ok(await call("qms.viewer", "GET", `plm/products?q=${run}`), "search");
    assert.deepEqual(found.map((r) => r.productCode).sort(), [P.active, P.fresh, P.obsolete].map((x) => x.part_number).sort());
    await expect(400, call("qms.viewer", "GET", "plm/products?q=P"), "1-char");
  });

  await step("쓰기 검증: 활성·신규 통과, 없음·타 사업장·단종 422", async () => {
    assert.equal(ok(await complaint("B3A", P.active.id), "active").productId, P.active.id);
    ok(await complaint("B3N", P.fresh.id), "fresh");
    assert.match(detail(await expect(422, complaint("B3M", crypto.randomUUID()), "missing")), /not found in PLM/);
    assert.match(detail(await expect(422, complaint("B3O", P.other.id), "other site")), /not found in PLM/);
    assert.match(detail(await expect(422, complaint("B3X", P.obsolete.id), "discontinued")), /obsolete/);
  });

  await step("리비전 규칙: Released·Superseded 허용, Obsolete·타 part 리비전 422", async () => {
    ok(await spec("B3S1", REV.released.id), "released");
    ok(await spec("B3S2", REV.superseded.id), "superseded");
    assert.match(detail(await expect(422, spec("B3S3", REV.obsolete.id), "obsolete rev")), /obsolete/);
    assert.match(detail(await expect(422, spec("B3S4", REV.otherPart.id), "other part rev")), /does not belong/);
  });

  await step("서비스 토큰: client_credentials 발급·재사용(호출 수 << 토큰 수)", async () => {
    assert.ok(issued >= 1 && issued <= 2, `tokens issued: ${issued}`);
  });

  await step("PLM 중단: 캐시 없는 쓰기 503, 캐시 표시 유지, 검색 503", async () => {
    await stop(live);
    await expect(503, complaint("B3D", crypto.randomUUID()), "uncached write");
    ok(await call("qms.viewer", "GET", `plm/products/${P.active.id}`), "cached display");
    await expect(503, call("qms.viewer", "GET", `plm/products?q=${run}`), "search");
    live = null;
  });

  console.log(`\nB-03 E2E PASS ${passed}`);
} catch (e) {
  console.error(e);
  process.exitCode = 1;
} finally {
  for (const c of children.reverse()) await stop(c).catch(() => {});
  fs.rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
}
