#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$ROOT/.server-logs"
mkdir -p "$LOG"

# cargo(Rust) PATH 보강 — Mother Rust API 기동용
[ -d "$HOME/.cargo/bin" ] && export PATH="$HOME/.cargo/bin:$PATH"

# .env.dev 로드 (DB/OIDC 기본값)
set -a
[ -f "$ROOT/AX-Platform/platform/.env.dev" ] && source "$ROOT/AX-Platform/platform/.env.dev"
set +a
PG_USER="${POSTGRES_USER:-greeme}"
PG_PASS="${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD in .env.dev or environment}"
PG_DB="${POSTGRES_DB:-axedp}"
OIDC_ISSUER="${KEYCLOAK_BASE:-http://localhost:8081}/realms/ax-enterprise"

port_up() { ss -tln | grep -q ":$1 "; }

echo "=== [1/4] Docker 인프라(15432, 8081) 기동 ==="
docker compose -f "$ROOT/AX-Platform/platform/infra/dev/docker-compose.yml" up -d
docker compose -f "$ROOT/AX-Platform/platform/infra/keycloak/docker-compose.yml" up -d --wait

echo "=== [2/4] Platform API 7종(4010~4070) 기동 ==="
start_api() {
  local app=$1 port=$2 schema=$3 auth=$4
  port_up "$port" && echo "[SKIP] $app :$port" && return
  (
    cd "$ROOT/AX-Platform/platform/apps/$app"
    export PORT="$port" AUTH_MODE="$auth" AX_OIDC_ISSUER="$OIDC_ISSUER"
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?schema=${schema}"
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    if [ "$app" = "mdm" ]; then
      export REDIS_STREAMS_URL="${REDIS_STREAMS_URL:-redis://127.0.0.1:16379}"
      export MDM_RELAY_MAP='{"com.ax.mdm.item.created.v1":[{"target":"wms","url":"http://127.0.0.1:4030/api/v1/internal/events/mdm-item-upserted"},{"target":"erp","url":"http://127.0.0.1:4020/api/v1/internal/events/mdm-item-upserted"},{"target":"erp-proto","url":"http://127.0.0.1:8000/api/v1/internal/events/mdm-item-upserted"},{"target":"mes","url":"http://127.0.0.1:4000/api/internal/events/mdm-item-upserted"},{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-item-upserted"},{"target":"scm","url":"http://127.0.0.1:4090/api/v1/internal/events/mdm-item-upserted"},{"target":"qms","url":"http://127.0.0.1:4070/api/v1/internal/events/mdm-item-upserted"},{"target":"crm","url":"http://127.0.0.1:4060/api/v1/internal/events"},{"target":"rnd","url":"http://127.0.0.1:4080/api/v1/internal/events/mdm-item-upserted"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/mdm-item-upserted"},{"target":"eis","url":"http://127.0.0.1:4100/api/eis/internal/events/mdm-item-upserted"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/mdm-item-upserted"}],"com.ax.mdm.item.updated.v1":[{"target":"wms","url":"http://127.0.0.1:4030/api/v1/internal/events/mdm-item-upserted"},{"target":"erp","url":"http://127.0.0.1:4020/api/v1/internal/events/mdm-item-upserted"},{"target":"erp-proto","url":"http://127.0.0.1:8000/api/v1/internal/events/mdm-item-upserted"},{"target":"mes","url":"http://127.0.0.1:4000/api/internal/events/mdm-item-upserted"},{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-item-upserted"},{"target":"scm","url":"http://127.0.0.1:4090/api/v1/internal/events/mdm-item-upserted"},{"target":"qms","url":"http://127.0.0.1:4070/api/v1/internal/events/mdm-item-upserted"},{"target":"crm","url":"http://127.0.0.1:4060/api/v1/internal/events"},{"target":"rnd","url":"http://127.0.0.1:4080/api/v1/internal/events/mdm-item-upserted"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/mdm-item-upserted"},{"target":"eis","url":"http://127.0.0.1:4100/api/eis/internal/events/mdm-item-upserted"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/mdm-item-upserted"}],"com.ax.mdm.item.deactivated.v1":[{"target":"wms","url":"http://127.0.0.1:4030/api/v1/internal/events/mdm-item-deactivated"},{"target":"erp","url":"http://127.0.0.1:4020/api/v1/internal/events/mdm-item-deactivated"},{"target":"erp-proto","url":"http://127.0.0.1:8000/api/v1/internal/events/mdm-item-deactivated"},{"target":"mes","url":"http://127.0.0.1:4000/api/internal/events/mdm-item-deactivated"},{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-item-deactivated"},{"target":"scm","url":"http://127.0.0.1:4090/api/v1/internal/events/mdm-item-deactivated"},{"target":"qms","url":"http://127.0.0.1:4070/api/v1/internal/events/mdm-item-deactivated"},{"target":"crm","url":"http://127.0.0.1:4060/api/v1/internal/events"},{"target":"rnd","url":"http://127.0.0.1:4080/api/v1/internal/events/mdm-item-deactivated"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/mdm-item-deactivated"},{"target":"eis","url":"http://127.0.0.1:4100/api/eis/internal/events/mdm-item-deactivated"}],"com.ax.mdm.partner.created.v1":[{"target":"erp","url":"http://127.0.0.1:4020/api/v1/internal/events/mdm-partner-upserted"},{"target":"crm","url":"http://127.0.0.1:4060/api/v1/internal/events"},{"target":"erp-proto","url":"http://127.0.0.1:8000/api/v1/internal/events/mdm-partner-upserted"},{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-partner-upserted"},{"target":"qms","url":"http://127.0.0.1:4070/api/v1/internal/events/mdm-partner-upserted"},{"target":"scm","url":"http://127.0.0.1:4090/api/v1/internal/events/mdm-partner-upserted"},{"target":"rnd","url":"http://127.0.0.1:4080/api/v1/internal/events/mdm-partner-upserted"},{"target":"eis","url":"http://127.0.0.1:4100/api/eis/internal/events/mdm-partner-upserted"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/mdm-partner-upserted"}],"com.ax.mdm.partner.updated.v1":[{"target":"erp","url":"http://127.0.0.1:4020/api/v1/internal/events/mdm-partner-upserted"},{"target":"crm","url":"http://127.0.0.1:4060/api/v1/internal/events"},{"target":"erp-proto","url":"http://127.0.0.1:8000/api/v1/internal/events/mdm-partner-upserted"},{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-partner-upserted"},{"target":"qms","url":"http://127.0.0.1:4070/api/v1/internal/events/mdm-partner-upserted"},{"target":"scm","url":"http://127.0.0.1:4090/api/v1/internal/events/mdm-partner-upserted"},{"target":"rnd","url":"http://127.0.0.1:4080/api/v1/internal/events/mdm-partner-upserted"},{"target":"eis","url":"http://127.0.0.1:4100/api/eis/internal/events/mdm-partner-upserted"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/mdm-partner-upserted"}],"com.ax.mdm.bom.released.v1":[{"target":"mes","url":"http://127.0.0.1:4000/api/internal/events/mdm-bom-released"},{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-bom-released"},{"target":"erp-proto","url":"http://127.0.0.1:8000/api/v1/internal/events/mdm-bom-released"}],"com.ax.mdm.org.updated.v1":[{"target":"fpnmrp","url":"http://127.0.0.1:3006/api/internal/events/mdm-org-updated"},{"target":"eis","url":"http://127.0.0.1:4100/api/eis/internal/events/mdm-org-updated"},{"target":"wms","url":"http://127.0.0.1:4030/api/v1/internal/events/mdm-org-updated"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/mdm-org-updated"}]}'
    fi
    # ERP EVENT_RELAY_MAP은 Rust ERP worker가 직접 처리 (아래 Rust ERP 블록 참조)
    [ "$app" = "qms" ] && export EVENT_RELAY_MAP='{"com.ax.qms.customer-claim.status-changed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.qms.capa.completed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.qms.defect-code.synced.v1":"http://127.0.0.1:4000/api/internal/events/qms-defect-code-synced","com.ax.qms.characteristic-code.synced.v1":"http://127.0.0.1:4000/api/internal/events/qms-characteristic-code-synced"}'
    [ "$app" = "wms" ] && export OUTBOX_TRANSPORT="http" OUTBOX_HTTP_GOODS_ISSUE_URL="http://127.0.0.1:4020/api/v1/internal/events/wms-goods-issue" OUTBOX_HTTP_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    [ "$app" = "plm" ] && export OUTBOX_TRANSPORT="http" OUTBOX_HTTP_REVISION_RELEASED_URL="http://127.0.0.1:4000/api/internal/events/plm-revision-released"
    if [ -f dist/main.js ]; then
      setsid nohup node dist/main.js > "$LOG/api-$app.log" 2>&1 &
    else
      setsid nohup npm run start:dev > "$LOG/api-$app.log" 2>&1 &
    fi
    echo "[START] $app :$port"
  )
}
start_api mdm 4010 mdm oidc
# AX-ERP Rust API(:4020) + Worker — NestJS ERP 대체
# 정본: AX-Platform/services/ax-erp (AX-ERP에서 이전됨)
# 기존 erp 스키마와 호환됨 (동일 테이블·컬럼)
# NestJS ERP로 되돌리려면: 이 블록을 주석처리하고 `start_api erp 4020 erp dual` 복원

# --- Rust ERP 스키마 사전 점검 (자동 마이그레이션 없음) ---
erp_schema_ok=true
erp_missing=""
_erp_check_col() {
  local tbl=$1 col=$2
  if ! PGPASSWORD="$PG_PASS" psql -U "$PG_USER" -h 127.0.0.1 -p 15432 -d "$PG_DB" -tAc \
    "SELECT 1 FROM information_schema.columns WHERE table_schema='erp' AND table_name='$tbl' AND column_name='$col'" 2>/dev/null | grep -q 1; then
    erp_schema_ok=false
    erp_missing="${erp_missing}  - erp.$tbl.$col\n"
  fi
}
_erp_check_tbl() {
  local tbl=$1
  if ! PGPASSWORD="$PG_PASS" psql -U "$PG_USER" -h 127.0.0.1 -p 15432 -d "$PG_DB" -tAc \
    "SELECT 1 FROM information_schema.tables WHERE table_schema='erp' AND table_name='$tbl'" 2>/dev/null | grep -q 1; then
    erp_schema_ok=false
    erp_missing="${erp_missing}  - erp.$tbl (테이블 없음)\n"
  fi
}
# 핵심 테이블 존재 여부
_erp_check_tbl customers
_erp_check_tbl sales_orders
_erp_check_tbl outbox
_erp_check_tbl inventory
# Worker backoff에 필요한 컬럼 (migration 0042)
_erp_check_col outbox next_retry_at
# NestJS→Rust 스키마 정렬 (migration 0043): timestamptz 타입 확인
if PGPASSWORD="$PG_PASS" psql -U "$PG_USER" -h 127.0.0.1 -p 15432 -d "$PG_DB" -tAc \
  "SELECT data_type FROM information_schema.columns WHERE table_schema='erp' AND table_name='customers' AND column_name='created_at'" 2>/dev/null | grep -q 'without'; then
  erp_schema_ok=false
  erp_missing="${erp_missing}  - erp.customers.created_at 타입이 timestamp(tz 아님) — migration 0043 필요\n"
fi

# Idempotency 인프라 (migration 0044)
_erp_check_tbl idempotency_keys
_erp_check_col billing_dues wms_ledger_id

if [ "$erp_schema_ok" != "true" ]; then
  echo ""
  echo "======================================================================="
  echo "[ERROR] Rust ERP에 필요한 스키마가 누락되어 ERP를 기동하지 않습니다."
  echo ""
  echo "누락 항목:"
  echo -e "$erp_missing"
  echo "적용 방법:"
  echo "  cd \$ROOT/AX-Platform/services/ax-erp"
  echo "  for f in migrations/0*.sql; do"
  echo "    PGPASSWORD=\$PG_PASS psql -U \$PG_USER -h 127.0.0.1 -p 15432 -d $PG_DB -f \"\$f\""
  echo "  done"
  echo ""
  echo "모든 migration은 IF NOT EXISTS/IF EXISTS를 사용하므로 기존 데이터에 안전합니다."
  echo "======================================================================="
  echo ""
elif ! port_up 4020; then
  (
    cd "$ROOT/AX-Platform/services/ax-erp"
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-csearch_path%3Derp"
    export AUTH_REQUIRED=true
    export KEYCLOAK_ISSUER="$OIDC_ISSUER"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    export PORT=4020
    setsid nohup cargo run --bin ax-erp-api --release > "$LOG/api-erp.log" 2>&1 &
  )
  echo "[START] ax-erp-api(Rust) :4020 (최초 실행 시 cargo 빌드로 기동이 지연될 수 있음)"
  # ERP Worker — outbox 이벤트를 WMS·CRM 등으로 릴레이
  (
    cd "$ROOT/AX-Platform/services/ax-erp"
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-csearch_path%3Derp"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    export EVENT_RELAY_MAP='{"com.ax.erp.shipment-instruction.issued.v1":["http://127.0.0.1:4030/api/v1/internal/events/erp-shipment-instruction-issued","http://127.0.0.1:4060/api/v1/internal/events"],"com.ax.erp.sales-order.confirmed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.sales-order.cancelled.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.invoice.issued.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.customer.updated.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.crm-handoff.completed.v1":"http://127.0.0.1:4060/api/v1/internal/events"}'
    setsid nohup cargo run --bin ax-erp-worker --release > "$LOG/erp-worker.log" 2>&1 &
  )
  echo "[START] ax-erp-worker(Rust)"
else
  echo "[SKIP] ax-erp-api :4020"
fi
# AX-WMS 신규 Rust API(:4030) 전환 (STD-ARC-10~13 / PG axedp.wms)
if ! port_up 4030; then
  (
    cd "$ROOT/AX-WMS/services"
    export APP_ENV=development WMS_API_BIND=127.0.0.1:4030
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-csearch_path%3Dwms"
    export OIDC_ISSUER="$OIDC_ISSUER" OIDC_AUDIENCE=ax-wms-web
    export OIDC_JWKS_URL="${OIDC_ISSUER}/protocol/openid-connect/certs"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    export OUTBOX_HTTP_GOODS_ISSUE_URL="http://127.0.0.1:4020/api/v1/internal/events/wms-goods-issue"
    export MDM_SNAPSHOT_URL="http://127.0.0.1:4010/api/v1/mdm/snapshot"
    export CORS_ALLOWED_ORIGINS="http://localhost:3002,http://localhost:3010"
    setsid nohup cargo run --bin ax-wms-api > "$LOG/api-wms.log" 2>&1 &
  )
  echo "[START] ax-wms-api(Rust) :4030"
else
  echo "[SKIP] ax-wms-api :4030"
fi
start_api plm 4040 plm dual
start_api archive 4050 archive dual
# AX-CRM은 신규 Rust 서비스(AX-CRM/services/ax-crm)가 API(:4060)와 포털(:3003)을 동시 제공
if ! port_up 4060; then
  (
    cd "$ROOT/AX-CRM/services/ax-crm"
    export PORT=4060 WEB_PORT=3003
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}"
    export OIDC_ISSUER="$OIDC_ISSUER" OIDC_AUDIENCE=ax-crm-web
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export EVENT_RELAY_MAP='{"com.ax.crm.erp-handoff.requested.v1":"http://127.0.0.1:4020/api/v1/internal/events/crm-erp-handoff-requested","com.ax.crm.customer-claim.referred.v1":"http://127.0.0.1:4070/api/v1/internal/events/crm-customer-claim-received"}'
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    # cargo run은 변경분을 다시 빌드하고 CARGO_TARGET_DIR(전역 ~/cargo-target 포함)을 따른다.
    # target/ 아래 고정 경로를 실행하면 오래된 바이너리가 뜰 수 있다(다른 Rust 모듈과 동일 방식).
    setsid nohup cargo run > "$LOG/api-crm.log" 2>&1 &
  )
  echo "[START] ax-crm(Rust) :4060 / web :3003"
else
  echo "[SKIP] ax-crm :4060"
fi
start_api qms 4070 qms dual

echo "=== [2.5/4] Mother Rust API 3종(4110~4130) 기동 ==="
start_mother_rust() {
  local app=$1 port=$2
  port_up "$port" && echo "[SKIP] $app :$port" && return
  local dir="$ROOT/AX-Platform/services/$app"
  [ -f "$dir/Cargo.toml" ] || { echo "[WARN] $app Cargo.toml 없음 - 건너뜀"; return; }
  command -v cargo >/dev/null 2>&1 || { echo "[WARN] cargo 없음 - $app 건너뜀"; return; }
  (
    cd "$dir"
    export PORT="$port"
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}"
    export KEYCLOAK_ISSUER="$OIDC_ISSUER"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    # HRP 사원·부서 이벤트 Fan-Out (MASTER_DATA_STANDARD 2·3단계)
    [ "$app" = "ax-hrp" ] && export HRP_RELAY_MAP='{"com.ax.hrp.employee.synced.v1":[{"target":"amp","url":"http://127.0.0.1:4120/api/v1/internal/events/hrp-employee-synced"},{"target":"mes","url":"http://127.0.0.1:4000/api/internal/events/hrp-employee-synced"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/hrp-employee-synced"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/hrp-employee-synced"}],"com.ax.hrp.department.synced.v1":[{"target":"amp","url":"http://127.0.0.1:4120/api/v1/internal/events/hrp-department-synced"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/hrp-department-synced"}]}'
    setsid nohup cargo run > "$LOG/$app.log" 2>&1 &
  )
  echo "[START] $app :$port (최초 실행 시 cargo 빌드로 기동이 지연될 수 있음)"
}
start_mother_rust ax-imp 4110
start_mother_rust ax-amp 4120
start_mother_rust ax-hrp 4130

echo "=== [3/4] 모듈 API (4000, 4080, 4090, 4100, 4150, 8000) 기동 ==="
port_up 4000 || (cd "$ROOT/AX-MES/api" && PORT=4000 INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup npm run start:dev > "$LOG/mes-api.log" 2>&1 &)
port_up 4080 || (cd "$ROOT/AX-R&D/apps/api" && PORT=4080 INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup node dist/main.js > "$LOG/rnd-api.log" 2>&1 &)
port_up 4090 || (cd "$ROOT/AX-SCM/apps/api" && PORT=4090 DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?schema=scm" INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup node dist/main.js > "$LOG/scm-api.log" 2>&1 &)
port_up 4100 || (cd "$ROOT/AX-EIS/eis-backend" && PORT=4100 DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-c%20search_path%3Deis,public" REDIS_URL="redis://127.0.0.1:16379" INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup node dist/main.js > "$LOG/eis-api.log" 2>&1 &)
if ! port_up 4150; then
  (
    cd "$ROOT/AX-EHS/services"
    export PORT=4150
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-c%20search_path%3Dehs,public"
    export KEYCLOAK_ISSUER="$OIDC_ISSUER" OIDC_AUDIENCE=ax-ehs-web
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    export MDM_BASE_URL="http://127.0.0.1:4010"
    setsid nohup cargo run --bin ax-ehs-api > "$LOG/ehs-api.log" 2>&1 &
  )
  echo "[START] ax-ehs-api(Rust) :4150"
else
  echo "[SKIP] ax-ehs-api :4150"
fi
port_up 8000 || (cd "$ROOT/AX-ERP/prototype" && DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/erp_proto" INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup app/.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000 > "$LOG/erp-api.log" 2>&1 &)

echo "=== [4/4] 포털(3010) 및 Web 11종 기동 ==="
port_up 3010 || (setsid nohup python3 -m http.server 3010 --directory "$ROOT/AX-Platform/platform/apps/all-in-one-portal" > "$LOG/portal.log" 2>&1 &)

start_standalone_web() {
  local name=$1 port=$2 dir=$3
  port_up "$port" && echo "[SKIP] $name :$port" && return
  (
    cd "$dir"
    if [ -f .next/standalone/server.js ]; then
      cp -rn .next/static .next/standalone/.next/ 2>/dev/null || true
      [ -d public ] && cp -rn public .next/standalone/ 2>/dev/null || true
      PORT="$port" HOSTNAME=0.0.0.0 setsid nohup node .next/standalone/server.js > "$LOG/$name.log" 2>&1 &
    else
      PORT="$port" setsid nohup npm run dev > "$LOG/$name.log" 2>&1 &
    fi
  )
  echo "[START] $name :$port (Next.js standalone)"
}

start_web() {
  local name=$1 port=$2 dir=$3
  port_up "$port" && echo "[SKIP] $name :$port" && return
  (cd "$dir" && PORT="$port" setsid nohup npm run dev > "$LOG/$name.log" 2>&1 &)
  echo "[START] $name :$port"
}
start_web mes-web   3000 "$ROOT/AX-MES/mes-portal"
start_web plm-web   3001 "$ROOT/AX-Platform/platform/apps/plm-web"
start_standalone_web wms-web 3002 "$ROOT/AX-WMS/apps/wms-web"
# crm-web(:3003)은 AX-CRM Rust 서비스가 함께 서빙함
start_web qms-web   3004 "$ROOT/AX-Platform/platform/apps/qms-web"
port_up 3006 && echo "[SKIP] ppmrp-web :3006" || (cd "$ROOT/AX-FPnMRP" && PORT=3006 DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?schema=ppmrp" INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup npm run dev > "$LOG/ppmrp-web.log" 2>&1 & echo "[START] ppmrp-web :3006 (PostgreSQL ppmrp)")
start_web rnd-web   3007 "$ROOT/AX-R&D/apps/web"
start_standalone_web eis-web 3008 "$ROOT/AX-EIS/eis-web"
port_up 3005 && echo "[SKIP] pm-web :3005" || (cd "$ROOT/AX-PM" && PORT=3005 DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?schema=pm" INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup npm run dev > "$LOG/pm-web.log" 2>&1 & echo "[START] pm-web :3005 (PostgreSQL pm)")
start_web scm-web   3009 "$ROOT/AX-SCM/apps/web"
start_standalone_web ehs-web 3014 "$ROOT/AX-EHS/apps/ehs-web"
start_web erp-web   5183 "$ROOT/AX-ERP/prototype/frontend"

sleep 5
ss -tln | grep -E "300|301[04]|40[0-9]0|41[0-9]0|5183|8000|8081|15432|16379"
