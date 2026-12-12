// H-08(실 Keycloak svc-qms-plm 관통) + B-04(R1/R2/R3/R6/R7) + G2-3(ECR→ECO→Baseline 릴리즈) 무우회 E2E 검증기.
// 전제: 실 Keycloak(:8081, ax-enterprise) 및 실 PostgreSQL(axedp, plm 001~006 적용)이 기동되어 있고, apps/plm이 빌드돼 있다.
// 실행: PLM_DATABASE_URL=postgresql://... KEYCLOAK_ADMIN_PASSWORD=... node collab/qms-plm/tests/h08-g23-real-keycloak-e2e.mjs
import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import crypto from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(here, "../../..");
const PLM_DIR = path.join(ROOT, "AX-Platform/platform/apps/plm");
const SEED_PLM_ACTORS = path.join(ROOT, "AX-Platform/platform/infra/keycloak/seed-plm-actors.sh");

const DB = process.env.PLM_DATABASE_URL;
if (!DB) {
  console.error("PLM_DATABASE_URL is required");
  process.exit(2);
}
const KC = (process.env.KEYCLOAK_BASE ?? "http://127.0.0.1:8081").replace(/\/$/, "");
const REALM = process.env.KEYCLOAK_REALM ?? "ax-enterprise";
const KC_ADMIN = process.env.KEYCLOAK_ADMIN ?? "admin";
const KC_ADMIN_PW = process.env.KEYCLOAK_ADMIN_PASSWORD;
if (!KC_ADMIN_PW) {
  console.error("KEYCLOAK_ADMIN_PASSWORD is required");
  process.exit(2);
}
const PORT = Number(process.env.VERIFY_PLM_PORT ?? "4049");
const API = `http://127.0.0.1:${PORT}/api/v1`;
const ISSUER = `${KC}/realms/${REALM}`;
const COMPANY = "1000";

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let passed = 0;
async function step(label, fn) {
  await fn();
  passed++;
  console.log(`  OK  ${label}`);
}

function decodeJwt(token) {
  const payload = token.split(".")[1];
  return JSON.parse(Buffer.from(payload, "base64url").toString("utf8"));
}

async function kcAdminToken() {
  const r = await fetch(`${KC}/realms/master/protocol/openid-connect/token`, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: "admin-cli",
      username: KC_ADMIN,
      password: KC_ADMIN_PW,
      grant_type: "password",
    }),
  });
  assert.equal(r.status, 200, `Keycloak admin login failed: HTTP ${r.status}`);
  return (await r.json()).access_token;
}

async function ensureSvcQmsPlm(adminToken) {
  const headers = { authorization: `Bearer ${adminToken}`, "content-type": "application/json" };
  const adminUrl = `${KC}/admin/realms/${REALM}`;

  // Ensure plm:viewer role exists
  const roleRes = await fetch(`${adminUrl}/roles`, {
    method: "POST",
    headers,
    body: JSON.stringify({ name: "plm:viewer", description: "PLM read-only role" }),
  });
  assert.ok([201, 409].includes(roleRes.status), `role plm:viewer create: ${roleRes.status}`);

  // Ensure svc-qms-plm confidential client_credentials client exists
  let clients = await (await fetch(`${adminUrl}/clients?clientId=svc-qms-plm`, { headers })).json();
  if (clients.length === 0) {
    const createRes = await fetch(`${adminUrl}/clients`, {
      method: "POST",
      headers,
      body: JSON.stringify({
        clientId: "svc-qms-plm",
        enabled: true,
        publicClient: false,
        serviceAccountsEnabled: true,
        standardFlowEnabled: false,
        directAccessGrantsEnabled: false,
        protocol: "openid-connect",
      }),
    });
    assert.equal(createRes.status, 201, `create svc-qms-plm: ${createRes.status}`);
    clients = await (await fetch(`${adminUrl}/clients?clientId=svc-qms-plm`, { headers })).json();
  }
  const clientUuid = clients[0].id;

  const mappers = [
    {
      name: "ax-sub",
      protocol: "openid-connect",
      protocolMapper: "oidc-usermodel-property-mapper",
      config: {
        "user.attribute": "id",
        "claim.name": "sub",
        "jsonType.label": "String",
        "access.token.claim": "true",
      },
    },
    {
      name: "ax-roles",
      protocol: "openid-connect",
      protocolMapper: "oidc-usermodel-realm-role-mapper",
      config: {
        multivalued: "true",
        "claim.name": "roles",
        "jsonType.label": "String",
        "access.token.claim": "true",
      },
    },
    {
      name: "ax-company-code",
      protocol: "openid-connect",
      protocolMapper: "oidc-usermodel-attribute-mapper",
      config: {
        "user.attribute": "company_code",
        "claim.name": "company_code",
        "jsonType.label": "String",
        "access.token.claim": "true",
      },
    },
  ];
  for (const mapper of mappers) {
    const res = await fetch(`${adminUrl}/clients/${clientUuid}/protocol-mappers/models`, {
      method: "POST",
      headers,
      body: JSON.stringify(mapper),
    });
    assert.ok([201, 409].includes(res.status), `mapper ${mapper.name}: ${res.status}`);
  }

  // Ensure unmanaged attributes enabled and set company_code on service account user
  const profile = await (await fetch(`${adminUrl}/users/profile`, { headers })).json();
  if (profile && profile.unmanagedAttributePolicy !== "ENABLED") {
    profile.unmanagedAttributePolicy = "ENABLED";
    await fetch(`${adminUrl}/users/profile`, { method: "PUT", headers, body: JSON.stringify(profile) });
  }
  const saUser = await (await fetch(`${adminUrl}/clients/${clientUuid}/service-account-user`, { headers })).json();
  saUser.attributes = { ...(saUser.attributes ?? {}), company_code: [COMPANY] };
  saUser.requiredActions = [];
  const putSa = await fetch(`${adminUrl}/users/${saUser.id}`, { method: "PUT", headers, body: JSON.stringify(saUser) });
  assert.ok([200, 204].includes(putSa.status), `update svc-qms-plm user: ${putSa.status}`);

  const viewerRole = await (await fetch(`${adminUrl}/roles/plm:viewer`, { headers })).json();
  const mapRole = await fetch(`${adminUrl}/users/${saUser.id}/role-mappings/realm`, {
    method: "POST",
    headers,
    body: JSON.stringify([{ id: viewerRole.id, name: viewerRole.name }]),
  });
  assert.ok([201, 204].includes(mapRole.status), `assign plm:viewer: ${mapRole.status}`);

  const secretObj = await (await fetch(`${adminUrl}/clients/${clientUuid}/client-secret`, { headers })).json();
  assert.ok(secretObj.value, "svc-qms-plm client secret missing");

  const tokRes = await fetch(`${ISSUER}/protocol/openid-connect/token`, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "client_credentials",
      client_id: "svc-qms-plm",
      client_secret: secretObj.value,
    }),
  });
  assert.equal(tokRes.status, 200, `svc-qms-plm token fetch failed: ${tokRes.status}`);
  return (await tokRes.json()).access_token;
}

async function passwordToken(username, password) {
  const r = await fetch(`${ISSUER}/protocol/openid-connect/token`, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "password",
      client_id: "ax-plm-api",
      username,
      password,
    }),
  });
  assert.equal(r.status, 200, `password grant for ${username} failed: HTTP ${r.status}`);
  return (await r.json()).access_token;
}

let server = null;
let serverErr = "";
try {
  // 0. Seed PLM 3-actor accounts via official script (idempotent)
  const seedRun = spawnSync("bash", [SEED_PLM_ACTORS], {
    env: { ...process.env, KEYCLOAK_BASE: KC, KEYCLOAK_REALM: REALM, KEYCLOAK_ADMIN: KC_ADMIN, KEYCLOAK_ADMIN_PASSWORD: KC_ADMIN_PW },
    encoding: "utf8",
  });
  assert.equal(seedRun.status, 0, `seed-plm-actors.sh failed:\n${seedRun.stdout}\n${seedRun.stderr}`);

  const adminToken = await kcAdminToken();
  const qmsSvcToken = await ensureSvcQmsPlm(adminToken);
  const actorPw = process.env.PLM_ACTOR_PASSWORD;
  if (!actorPw) {
    console.error("PLM_ACTOR_PASSWORD is required");
    process.exit(2);
  }
  const engToken = await passwordToken("plm.engineer", actorPw);
  const revToken = await passwordToken("plm.reviewer", actorPw);
  const appToken = await passwordToken("plm.approver", actorPw);

  await step("H-08/B-02 실 Keycloak svc-qms-plm 및 PLM 3-actor RS256 토큰 클레임 검증", async () => {
    const q = decodeJwt(qmsSvcToken);
    assert.ok(q.sub, "svc-qms-plm sub missing");
    assert.equal(q.azp, "svc-qms-plm");
    assert.equal(q.company_code, COMPANY);
    assert.ok(q.roles?.includes("plm:viewer"), "plm:viewer role missing");
    assert.ok(!q.roles?.includes("plm:engineer"), "svc-qms-plm must not have write roles");

    const subs = new Set([decodeJwt(engToken).sub, decodeJwt(revToken).sub, decodeJwt(appToken).sub]);
    assert.equal(subs.size, 3, "PLM 3 actors must have distinct subs");
  });

  // Start ephemeral OIDC-mode PLM API on PORT
  server = spawn(process.execPath, ["dist/main.js"], {
    cwd: PLM_DIR,
    env: {
      ...process.env,
      PORT: String(PORT),
      DATABASE_URL: DB,
      AUTH_MODE: "oidc",
      OIDC_ISSUER: ISSUER,
      OUTBOX_TRANSPORT: "log",
    },
    stdio: ["ignore", "ignore", "pipe"],
  });
  server.stderr.on("data", (chunk) => { serverErr = (serverErr + chunk).slice(-4000); });
  for (let i = 0; i < 60; i++) {
    if (server.exitCode !== null) throw new Error(`PLM exited early: ${serverErr}`);
    try { if ((await fetch(`${API}/health`)).ok) break; } catch { /* wait */ }
    await sleep(300);
  }
  assert.ok((await fetch(`${API}/health`)).ok, `PLM health failed: ${serverErr}`);

  const call = async (token, method, p, body, extra = {}) => {
    const headers = { ...extra };
    if (token) headers.authorization = `Bearer ${token}`;
    if (body !== undefined) headers["content-type"] = "application/json";
    if (method !== "GET") headers["idempotency-key"] = crypto.randomUUID();
    const r = await fetch(`${API}/${p}`, { method, headers, body: body !== undefined ? JSON.stringify(body) : undefined });
    return { status: r.status, body: (r.headers.get("content-type") ?? "").includes("json") ? await r.json() : await r.text() };
  };

  const run = Date.now().toString(36).toUpperCase();

  await step("H-08 인증·최소권한 경계: 무토큰 401, svc-qms-plm 쓰기 403", async () => {
    assert.equal((await call(null, "GET", "products")).status, 401);
    assert.equal(
      (await call(qmsSvcToken, "POST", "products", { productCode: `DENY-${run}`, productName: "Denied", productType: "PRODUCT", baseUom: "EA" })).status,
      403,
    );
  });

  let productA, compB, revA, revB, structV1, ecr, eco;

  await step("제품·부품 생성 및 Rev A 3-actor SoD 릴리즈 (유효기간 2026-01-01~2026-06-30)", async () => {
    const pA = await call(engToken, "POST", "products", {
      productCode: `H08-A-${run}`, productName: "제어보드 A", productType: "PRODUCT", productGroup: `GRP-PCB-${run}`, baseUom: "EA",
    });
    assert.equal(pA.status, 201, JSON.stringify(pA.body));
    productA = pA.body;

    const pB = await call(engToken, "POST", "products", {
      productCode: `H08-B-${run}`, productName: "MCU 칩 B", productType: "COMPONENT", productGroup: `GRP-IC-${run}`, baseUom: "EA",
    });
    assert.equal(pB.status, 201, JSON.stringify(pB.body));
    compB = pB.body;

    // Release Component B Rev A first (required for EBOM release)
    const compRev = (await call(engToken, "POST", `products/${compB.id}/revisions`, { revisionCode: "A", effectiveFrom: "2026-01-01" })).body;
    assert.equal((await call(engToken, "POST", `revisions/${compRev.id}/submit`)).status, 200);
    assert.equal((await call(revToken, "POST", `revisions/${compRev.id}/review`, { comment: "comp ok" })).status, 200);
    assert.equal((await call(appToken, "POST", `revisions/${compRev.id}/release`, { comment: "comp rel" })).status, 200);

    // Product A Rev A with effectiveFrom..effectiveTo
    revA = (await call(engToken, "POST", `products/${productA.id}/revisions`, { revisionCode: "A", effectiveFrom: "2026-01-01" })).body;
    assert.equal(
      (await call(engToken, "PATCH", `revisions/${revA.id}`, { effectiveTo: "2026-06-30" }, { "if-match-version": String(revA.version) })).status,
      200,
    );
    assert.equal((await call(engToken, "POST", `revisions/${revA.id}/submit`)).status, 200);
    assert.equal((await call(revToken, "POST", `revisions/${revA.id}/review`, { comment: "revA ok" })).status, 200);
    assert.equal((await call(appToken, "POST", `revisions/${revA.id}/release`, { comment: "revA rel" })).status, 200);
  });

  await step("REQ-QP-001 R6(productGroup) & R3(asOf 일자별 유효 리비전) 실 svc-qms-plm 토큰 조회", async () => {
    const byGroup = await call(qmsSvcToken, "GET", `products?productGroup=GRP-PCB-${run}`);
    assert.equal(byGroup.status, 200);
    assert.equal(byGroup.body.items.length, 1);
    assert.equal(byGroup.body.items[0].id, productA.id);

    const hit = await call(qmsSvcToken, "GET", `products/${productA.id}/revisions?status=RELEASED&asOf=2026-03-15`);
    assert.equal(hit.status, 200);
    assert.deepEqual(hit.body.map((r) => r.revisionCode), ["A"]);

    const miss = await call(qmsSvcToken, "GET", `products/${productA.id}/revisions?status=RELEASED&asOf=2026-08-01`);
    assert.equal(miss.status, 200);
    assert.deepEqual(miss.body, []);

    const badDate = await call(qmsSvcToken, "GET", `products/${productA.id}/revisions?asOf=2026-02-31`);
    assert.equal(badDate.status, 400);
  });

  await step("G2-3 ECR 생성 → 제출 → 영향분석 Snapshot → SoD 403 → R2 OBSOLETE 차단 검증", async () => {
    revB = (await call(engToken, "POST", `products/${productA.id}/revisions`, { revisionCode: "B", effectiveFrom: "2026-07-01" })).body;
    structV1 = (await call(engToken, "POST", `revisions/${revB.id}/structures`, {
      structureVersion: "1",
      effectiveFrom: "2026-07-01",
      lines: [{ sequence: 10, componentProductId: compB.id, quantity: "2", scrapRate: "0.01" }],
    })).body;
    assert.equal((await call(engToken, "POST", `revisions/${revB.id}/submit`)).status, 200);
    assert.equal((await call(revToken, "POST", `revisions/${revB.id}/review`, { comment: "revB ok" })).status, 200);
    assert.equal((await call(engToken, "POST", `structures/${structV1.id}/submit`)).status, 200);
    assert.equal((await call(revToken, "POST", `structures/${structV1.id}/review`, { comment: "bom ok" })).status, 200);

    const ecrRes = await call(engToken, "POST", "engineering-changes", {
      type: "ECR", title: `EMI 개선 ${run}`, reason: "방사 노이즈 저감", priority: "HIGH",
    });
    assert.equal(ecrRes.status, 201, JSON.stringify(ecrRes.body));
    ecr = ecrRes.body;

    assert.equal((await call(engToken, "POST", `engineering-changes/${ecr.id}/submit`)).status, 200);
    // Approving without impacts must fail 409
    assert.equal((await call(appToken, "POST", `engineering-changes/${ecr.id}/approve`, { comment: "no impact" })).status, 409);

    // Reviewer adds impact snapshot → ECR transitions to IMPACT_ANALYSIS
    const impRes = await call(revToken, "POST", `engineering-changes/${ecr.id}/impacts`, {
      targetType: "PRODUCT", targetId: productA.id, impactType: "FUNCTION", disposition: "CHANGE_REQUIRED", comment: "Rev B 전환",
    });
    assert.equal(impRes.status, 201, JSON.stringify(impRes.body));
    const ecrRefreshed = (await call(qmsSvcToken, "GET", `engineering-changes/${ecr.id}`)).body;
    assert.equal(ecrRefreshed.status, "IMPACT_ANALYSIS");
    assert.equal(ecrRefreshed.impacts.length, 1);

    // Engineer self-approve blocked 403 (role/SoD)
    assert.equal((await call(engToken, "POST", `engineering-changes/${ecr.id}/approve`, { comment: "self" })).status, 403);

    // R2 OBSOLETE blocked for Product A (open ECR) and Component B (active EBOM)
    const pALatest = (await call(qmsSvcToken, "GET", `products/${productA.id}`)).body;
    assert.equal(
      (await call(engToken, "PATCH", `products/${productA.id}`, { status: "OBSOLETE" }, { "if-match-version": String(pALatest.version) })).status,
      409,
    );
    const pBLatest = (await call(qmsSvcToken, "GET", `products/${compB.id}`)).body;
    assert.equal(
      (await call(engToken, "PATCH", `products/${compB.id}`, { status: "OBSOLETE" }, { "if-match-version": String(pBLatest.version) })).status,
      409,
    );
  });

  await step("G2-3 ECR 승인 → ECO 전환 → Action 완료 → ECO 완료(원자적 Structure·Rev B 릴리즈 + Rev A Supersede)", async () => {
    const appEcr = await call(appToken, "POST", `engineering-changes/${ecr.id}/approve`, { comment: "ECR 승인" });
    assert.equal(appEcr.status, 200, JSON.stringify(appEcr.body));
    assert.equal(appEcr.body.status, "APPROVED");

    const ecoRes = await call(engToken, "POST", `engineering-changes/${ecr.id}/convert-to-eco`);
    assert.equal(ecoRes.status, 201, JSON.stringify(ecoRes.body));
    eco = ecoRes.body;
    assert.equal(eco.type, "ECO");
    assert.equal(eco.parentEcrId, ecr.id);
    assert.equal(eco.impacts.length, 1);

    const actRes = await call(engToken, "POST", `engineering-changes/${eco.id}/actions`, {
      actionType: "CREATE_REVISION", ownerId: "plm-engineer", resultRef: revB.id,
    });
    assert.equal(actRes.status, 201, JSON.stringify(actRes.body));
    const action = actRes.body;

    assert.equal((await call(engToken, "POST", `engineering-changes/${eco.id}/submit`)).status, 200);
    assert.equal((await call(appToken, "POST", `engineering-changes/${eco.id}/approve`, { comment: "ECO 승인" })).status, 200);
    assert.equal((await call(engToken, "POST", `engineering-changes/${eco.id}/start`)).status, 200);

    // Completing before action completed must fail 409
    assert.equal(
      (await call(appToken, "POST", `engineering-changes/${eco.id}/complete`, { comment: "early", releaseRevisionIds: [revB.id] })).status,
      409,
    );

    // Complete Action then Complete ECO atomically
    assert.equal((await call(engToken, "PATCH", `engineering-changes/${eco.id}/actions/${action.id}`, { status: "COMPLETED" })).status, 200);
    const done = await call(appToken, "POST", `engineering-changes/${eco.id}/complete`, {
      comment: "ECO 완료 및 Rev B 기준선 릴리즈",
      releaseRevisionIds: [revB.id],
      releaseStructureIds: [structV1.id],
    });
    assert.equal(done.status, 200, JSON.stringify(done.body));
    assert.equal(done.body.status, "COMPLETED");

    // Verify QMS svc-qms-plm sees Rev B effective on 2026-12-06, Rev A superseded, and Where-used
    const effB = await call(qmsSvcToken, "GET", `products/${productA.id}/revisions?status=RELEASED&asOf=2026-12-06`);
    assert.equal(effB.status, 200);
    assert.deepEqual(effB.body.map((r) => r.revisionCode), ["B"]);
    assert.equal(effB.body[0].changeId, eco.id);

    const revAAfter = (await call(qmsSvcToken, "GET", `revisions/${revA.id}`)).body;
    assert.equal(revAAfter.status, "SUPERSEDED");

    const whereUsed = (await call(qmsSvcToken, "GET", `products/${compB.id}/where-used`)).body;
    assert.ok(whereUsed.some((w) => w.parentProductId === productA.id));
  });

  await step("R2 참조 없는 활성 제품 OBSOLETE 전이 성공", async () => {
    const pC = (await call(engToken, "POST", "products", {
      productCode: `H08-C-${run}`, productName: "단종 대상 제품", productType: "PRODUCT", baseUom: "EA",
    })).body;
    const active = await call(engToken, "PATCH", `products/${pC.id}`, { status: "ACTIVE" }, { "if-match-version": String(pC.version) });
    assert.equal(active.status, 200);
    const obs = await call(engToken, "PATCH", `products/${pC.id}`, { status: "OBSOLETE" }, { "if-match-version": String(active.body.version) });
    assert.equal(obs.status, 200, JSON.stringify(obs.body));
    assert.equal(obs.body.status, "OBSOLETE");
  });

  console.log(`\nH-08 + G2-3 REAL KEYCLOAK E2E PASS ${passed}/${passed} · FAIL 0 · SKIP 0`);
} catch (error) {
  console.error(error);
  process.exitCode = 1;
} finally {
  if (server && server.exitCode === null) {
    server.kill();
    await new Promise((r) => server.once("exit", r));
  }
}
