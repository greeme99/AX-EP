// 10순위 E2E: 실 Keycloak(:8081) + 실 PostgreSQL(axedp) + 실 Platform PLM(:4049) + 실 QMS(:4079, PLM_API_CONTRACT=platform)
// 검증: QMS가 Platform PLM 정본에서 제품 조회(R1/R2b), R3(asOf 유효 리비전), R4(CC/SC/KPC 특별특성), 검사기준 생성, R5(릴리즈 이벤트 캐시 무효화)를 무우회 관통한다.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import crypto from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(here, "../../..");
const PLM_DIR = path.join(ROOT, "AX-Platform/platform/apps/plm");
const QMS_DIR = path.join(ROOT, "AX-Platform/platform/apps/qms");

const PLM_DB = process.env.PLM_DATABASE_URL;
const QMS_DB = process.env.QMS_DATABASE_URL;
const KC_ADMIN_PW = process.env.KEYCLOAK_ADMIN_PASSWORD;
const PLM_PW = process.env.PLM_ACTOR_PASSWORD;
const QMS_PW = process.env.QMS_ACTOR_PASSWORD;
if (!PLM_DB || !QMS_DB || !KC_ADMIN_PW || !PLM_PW || !QMS_PW) {
  console.error("Required env: PLM_DATABASE_URL, QMS_DATABASE_URL, KEYCLOAK_ADMIN_PASSWORD, PLM_ACTOR_PASSWORD, QMS_ACTOR_PASSWORD");
  process.exit(2);
}

const KC = (process.env.KEYCLOAK_BASE ?? "http://127.0.0.1:8081").replace(/\/$/, "");
const REALM = process.env.KEYCLOAK_REALM ?? "ax-enterprise";
const ISSUER = `${KC}/realms/${REALM}`;
const PLM_PORT = 4049;
const QMS_PORT = 4079;
const PLM_API = `http://127.0.0.1:${PLM_PORT}/api/v1`;
const QMS_API = `http://127.0.0.1:${QMS_PORT}/api/v1`;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let passed = 0;
async function step(label, fn) {
  await fn();
  passed++;
  console.log(`  OK  ${label}`);
}

async function passwordToken(clientId, username, password) {
  const r = await fetch(`${ISSUER}/protocol/openid-connect/token`, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "password", client_id: clientId, username, password }),
  });
  assert.equal(r.status, 200, `token ${clientId}/${username}: HTTP ${r.status}`);
  return (await r.json()).access_token;
}

async function getSvcQmsPlmSecret() {
  const adm = await (await fetch(`${KC}/realms/master/protocol/openid-connect/token`, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ client_id: "admin-cli", username: "admin", password: KC_ADMIN_PW, grant_type: "password" }),
  })).json();
  const h = { authorization: `Bearer ${adm.access_token}` };
  const clients = await (await fetch(`${KC}/admin/realms/${REALM}/clients?clientId=svc-qms-plm`, { headers: h })).json();
  assert.ok(clients[0]?.id, "svc-qms-plm client not seeded");
  const sec = await (await fetch(`${KC}/admin/realms/${REALM}/clients/${clients[0].id}/client-secret`, { headers: h })).json();
  return sec.value;
}

const procs = [];
function boot(cwd, env, healthUrl) {
  const p = spawn(process.execPath, ["dist/main.js"], { cwd, env: { ...process.env, ...env }, stdio: ["ignore", "ignore", "pipe"] });
  let err = "";
  p.stderr.on("data", (c) => { err = (err + c).slice(-3000); });
  procs.push(p);
  return (async () => {
    for (let i = 0; i < 60; i++) {
      if (p.exitCode !== null) throw new Error(`Process in ${cwd} exited early: ${err}`);
      try { if ((await fetch(healthUrl)).ok) return; } catch { /* wait */ }
      await sleep(300);
    }
    throw new Error(`Timeout waiting for ${healthUrl}: ${err}`);
  })();
}

try {
  const svcSecret = await getSvcQmsPlmSecret();
  const plmEng = await passwordToken("ax-plm-api", "plm.engineer", PLM_PW);
  const plmRev = await passwordToken("ax-plm-api", "plm.reviewer", PLM_PW);
  const plmApp = await passwordToken("ax-plm-api", "plm.approver", PLM_PW);
  const qmsEng = await passwordToken("ax-qms-api", "qms.engineer", QMS_PW);
  const qmsViewer = await passwordToken("ax-qms-api", "qms.viewer", QMS_PW);

  await boot(PLM_DIR, { PORT: String(PLM_PORT), DATABASE_URL: PLM_DB, AUTH_MODE: "oidc", OIDC_ISSUER: ISSUER, OUTBOX_TRANSPORT: "log" }, `${PLM_API}/health`);
  await boot(QMS_DIR, {
    PORT: String(QMS_PORT),
    DATABASE_URL: QMS_DB,
    AUTH_MODE: "oidc",
    OIDC_ISSUER: ISSUER,
    OIDC_ALLOWED_AZP: "ax-qms-web,ax-qms-api",
    PLM_API_CONTRACT: "platform",
    PLM_API_BASE_URL: PLM_API,
    PLM_TOKEN_URL: `${ISSUER}/protocol/openid-connect/token`,
    PLM_CLIENT_ID: "svc-qms-plm",
    PLM_CLIENT_SECRET: svcSecret,
  }, `${QMS_API}/health`);

  const call = async (base, token, method, p, body) => {
    const headers = { authorization: `Bearer ${token}` };
    if (body !== undefined) headers["content-type"] = "application/json";
    if (method !== "GET") headers["idempotency-key"] = crypto.randomUUID();
    const r = await fetch(`${base}/${p}`, { method, headers, body: body !== undefined ? JSON.stringify(body) : undefined });
    return { status: r.status, body: (r.headers.get("content-type") ?? "").includes("json") ? await r.json() : await r.text() };
  };

  const run = Date.now().toString(36).toUpperCase();
  let product, revA;

  await step("PLM에서 제품·Rev A·R4 특별특성(CC-01) 등록 후 3-actor SoD 릴리즈", async () => {
    product = (await call(PLM_API, plmEng, "POST", "products", {
      productCode: `P10-${run}`, productName: "QMS 정본 연계 보드", productType: "PRODUCT", productGroup: "PCB-QMS", baseUom: "EA",
    })).body;
    revA = (await call(PLM_API, plmEng, "POST", `products/${product.id}/revisions`, {
      revisionCode: "A", effectiveFrom: "2026-01-01",
    })).body;
    const ch = await call(PLM_API, plmEng, "POST", `revisions/${revA.id}/characteristics`, {
      code: "CC-01", name: "절연 내압", category: "CC", nominalValue: "1500", lowerLimit: "1450", upperLimit: "1550", unit: "V",
    });
    assert.equal(ch.status, 201, JSON.stringify(ch.body));
    assert.equal((await call(PLM_API, plmEng, "POST", `revisions/${revA.id}/submit`)).status, 200);
    assert.equal((await call(PLM_API, plmRev, "POST", `revisions/${revA.id}/review`, { comment: "ok" })).status, 200);
    assert.equal((await call(PLM_API, plmApp, "POST", `revisions/${revA.id}/release`, { comment: "rel" })).status, 200);
  });

  await step("QMS(PLM_API_CONTRACT=platform)가 제품·R3(asOf)·R4(특별특성) 조회 및 검사기준 생성 통과", async () => {
    const p = await call(QMS_API, qmsViewer, "GET", `plm/products/${product.id}`);
    assert.equal(p.status, 200, JSON.stringify(p.body));
    assert.equal(p.body.productCode, product.productCode);
    assert.equal(p.body.currentRevisionId, revA.id);

    const eff = await call(QMS_API, qmsViewer, "GET", `plm/products/${product.id}/effective-revisions?asOf=2026-12-07`);
    assert.equal(eff.status, 200);
    assert.deepEqual(eff.body.map((r) => r.id), [revA.id]);

    const chars = await call(QMS_API, qmsViewer, "GET", `plm/revisions/${revA.id}/characteristics`);
    assert.equal(chars.status, 200);
    assert.equal(chars.body[0]?.code, "CC-01");
    assert.equal(chars.body[0]?.category, "CC");

    const spec = await call(QMS_API, qmsEng, "POST", "inspection-specifications", {
      code: `SPEC-P10-${run}`, revision: "A", inspectionType: "FINAL",
      productId: product.id, productRevisionId: revA.id, effectiveFrom: new Date().toISOString(),
      characteristics: [{ code: "CC-01", name: "절연 내압", valueType: "NUMERIC", required: true, lowerSpecLimit: "1450", upperSpecLimit: "1550", unit: "V" }],
    });
    assert.equal(spec.status, 201, JSON.stringify(spec.body));
  });

  await step("R5: QMS 리비전 릴리즈 이벤트 수신 시 해당 제품 캐시 즉시 무효화", async () => {
    const inv = await call(QMS_API, qmsEng, "POST", "plm/events/revision-released", {
      type: "com.ax.plm.revision.released.v1",
      data: { productId: product.id, revisionId: revA.id, revisionCode: "A" },
    });
    assert.equal(inv.status, 200, JSON.stringify(inv.body));
    assert.equal(inv.body.invalidated, true);
    assert.ok(inv.body.evicted >= 1, `expected cache eviction, got ${JSON.stringify(inv.body)}`);
  });

  console.log(`\nP10 QMS↔PLATFORM PLM E2E PASS ${passed}/${passed} · FAIL 0 · SKIP 0`);
} catch (error) {
  console.error(error);
  process.exitCode = 1;
} finally {
  for (const p of procs) {
    if (p.exitCode === null) {
      p.kill();
      await new Promise((r) => p.once("exit", r));
    }
  }
}
