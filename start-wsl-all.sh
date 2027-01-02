#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$ROOT/.server-logs"
mkdir -p "$LOG"

# cargo(Rust) PATH 보강 — Mother Rust API 기동용
[ -d "$HOME/.cargo/bin" ] && export PATH="$HOME/.cargo/bin:$PATH"
# Linux node 보장 — 없으면 Windows node(/mnt/c)가 잡혀 Node 서비스가 기동에 실패한다.
case "$(command -v node || true)" in
  ""|/mnt/*) NODE_BIN="$(ls -d "$HOME"/.local/share/fnm/node-versions/*/installation/bin 2>/dev/null | sort -V | tail -1)"
    [ -n "$NODE_BIN" ] || { echo "[ERROR] Linux node 미발견 - fnm 설정 확인 필요" >&2; exit 1; }
    export PATH="$NODE_BIN:$PATH" ;;
esac

# .env.dev 로드 (DB/OIDC 기본값)
set -a
[ -f "$ROOT/AX-Platform/platform/.env.dev" ] && source "$ROOT/AX-Platform/platform/.env.dev"
set +a
# HRP MDM 자격증명과 테스트 비밀번호는 다른 서비스 프로세스에 전달하지 않는다.
export -n MDM_SNAPSHOT_URL HRP_MDM_TOKEN_URL HRP_MDM_CLIENT_ID HRP_MDM_CLIENT_SECRET HRP_TEST_PASSWORD
PG_USER="${POSTGRES_USER:-greeme}"
PG_PASS="${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"
PG_DB="${POSTGRES_DB:-axedp}"
OIDC_ISSUER="${KEYCLOAK_BASE:-http://localhost:8081}/realms/ax-enterprise"

port_up() { ss -tln | grep -q ":$1 "; }

echo "=== [1/4] Docker 인프라(15432, 16379, 8081, 1883, 8080) 기동 ==="
docker compose -f "$ROOT/AX-Platform/platform/infra/dev/docker-compose.yml" up -d --wait
docker compose -f "$ROOT/AX-Platform/platform/infra/keycloak/docker-compose.yml" up -d --wait
# compose에 없는 단독 컨테이너. 있으면 재시작, 없으면 생성한다.
ensure_container() {
  local name=$1; shift
  if docker container inspect "$name" >/dev/null 2>&1; then docker start "$name" >/dev/null; else docker run -d --name "$name" "$@" >/dev/null; fi \
    && echo "[UP] $name" || echo "[FAIL] $name"
}
ensure_container ax-mqtt -p 127.0.0.1:1883:1883 eclipse-mosquitto:2 \
  sh -c 'printf "listener 1883 0.0.0.0\nallow_anonymous true\n" > /tmp/m.conf && mosquitto -c /tmp/m.conf'
ensure_container ax-gateway -p 127.0.0.1:8080:8080 --add-host host.docker.internal:host-gateway \
  -v "$ROOT/AX-Platform/platform/infra/gateway/nginx.host.conf:/etc/nginx/nginx.conf:ro" nginx:1.27-alpine
for db in "$PG_DB" mes_db axplatform erp_proto; do
  docker exec ax-postgres psql -U "$PG_USER" -d postgres -Atc "SELECT 1 FROM pg_database WHERE datname='$db'" | grep -q 1 || echo "[WARN] DB 없음: $db"
done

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
    [ "$app" = "qms" ] && export EVENT_RELAY_MAP='{"com.ax.qms.customer-claim.status-changed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.qms.capa.completed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.qms.defect-code.synced.v1":"http://127.0.0.1:4000/api/internal/events/qms-defect-code-synced","com.ax.qms.characteristic-code.synced.v1":"http://127.0.0.1:4000/api/internal/events/qms-characteristic-code-synced"}'
    [ "$app" = "wms" ] && export OUTBOX_TRANSPORT="http" OUTBOX_HTTP_GOODS_ISSUE_URL="http://127.0.0.1:4020/api/v1/internal/events/wms-goods-issue"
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
# ERP는 Rust API(:4020) + Outbox Worker로 기동한다 (erp-web :5184가 사용).
ERP_RUST_DIR="${ERP_RUST_DIR:-$HOME/workspace/AX-EP-rust/AX-Platform/services/ax-erp}"
start_erp_rust() (
  cd "$ERP_RUST_DIR" || { echo "[FAIL] Rust ERP 경로 없음: $ERP_RUST_DIR"; exit 1; }
  if [ ! -x target/release/ax-erp-api ] || [ ! -x target/release/ax-erp-worker ]; then
    cargo build --release --bin ax-erp-api --bin ax-erp-worker || { echo "[FAIL] Rust ERP 빌드 실패"; exit 1; }
  fi
  export PORT=4020 RUST_LOG="${RUST_LOG:-info}" AUTH_REQUIRED=true KEYCLOAK_ISSUER="$OIDC_ISSUER"
  export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-csearch_path%3Derp"
  export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
  export EVENT_RELAY_MAP='{"com.ax.erp.shipment-instruction.issued.v1":["http://127.0.0.1:4030/api/v1/internal/events/erp-shipment-instruction-issued","http://127.0.0.1:4060/api/v1/internal/events"],"com.ax.erp.sales-order.confirmed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.sales-order.cancelled.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.invoice.issued.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.customer.updated.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.crm-handoff.completed.v1":"http://127.0.0.1:4060/api/v1/internal/events"}'
  if port_up 4020; then echo "[SKIP] ax-erp-api :4020"; else
    setsid nohup ./target/release/ax-erp-api > "$LOG/api-erp.log" 2>&1 < /dev/null &
    echo "[START] ax-erp-api(Rust) :4020"
  fi
  if pgrep -x ax-erp-worker >/dev/null; then echo "[SKIP] ax-erp-worker"; else
    setsid nohup ./target/release/ax-erp-worker > "$LOG/erp-worker.log" 2>&1 < /dev/null &
    echo "[START] ax-erp-worker(Rust)"
  fi
)
start_erp_rust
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
# 출고 실적 등 wms.outbox 이벤트를 ERP(:4020)로 전송한다.
if pgrep -x ax-wms-worker >/dev/null; then
  echo "[SKIP] ax-wms-worker"
else
  (
    cd "$ROOT/AX-WMS/services"
    export RUST_LOG="${RUST_LOG:-info}"
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-csearch_path%3Dwms"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export ARCHIVE_URL="http://127.0.0.1:4050/api/v1/internal/events/archive"
    export OUTBOX_HTTP_GOODS_ISSUE_URL="http://127.0.0.1:4020/api/v1/internal/events/wms-goods-issue"
    setsid nohup cargo run --bin ax-wms-worker > "$LOG/wms-worker.log" 2>&1 < /dev/null &
  )
  echo "[START] ax-wms-worker(Rust)"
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
if ! port_up 4070; then
  (
    cd "$ROOT/AX-QMS/services"
    export PORT=4070 QMS_PORT=4070
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    export EVENT_RELAY_MAP='{"com.ax.qms.customer-claim.status-changed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.qms.capa.completed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.qms.defect-code.synced.v1":"http://127.0.0.1:4000/api/internal/events/qms-defect-code-synced","com.ax.qms.characteristic-code.synced.v1":"http://127.0.0.1:4000/api/internal/events/qms-characteristic-code-synced"}'
    setsid nohup cargo run --bin ax-qms-api > "$LOG/api-qms.log" 2>&1 &
  )
  echo "[START] ax-qms(Rust) :4070"
else
  echo "[SKIP] ax-qms :4070"
fi

echo "=== [2.5/4] Mother Rust API 4종(4110~4140) 기동 ==="
start_mother_rust() {
  local app=$1 port=$2
  port_up "$port" && echo "[SKIP] $app :$port" && return
  local dir="$ROOT/AX-Platform/services/$app"
  [ "$app" = "ax-hrp" ] && dir="$ROOT/AX-HRP/services/ax-hrp"
  [ -f "$dir/Cargo.toml" ] || { echo "[WARN] $app Cargo.toml 없음 - 건너뜀"; return; }
  command -v cargo >/dev/null 2>&1 || { echo "[WARN] cargo 없음 - $app 건너뜀"; return; }
  (
    cd "$dir"
    export PORT="$port"
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}"
    export KEYCLOAK_ISSUER="$OIDC_ISSUER"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    if [ "$app" = "ax-hrp" ]; then
      export MDM_SNAPSHOT_URL HRP_MDM_TOKEN_URL HRP_MDM_CLIENT_ID HRP_MDM_CLIENT_SECRET
    fi
    # HRP 사원·부서 이벤트 Fan-Out (MASTER_DATA_STANDARD 2·3단계)
    [ "$app" = "ax-hrp" ] && export HRP_RELAY_MAP='{"com.ax.hrp.employee.synced.v1":[{"target":"amp","url":"http://127.0.0.1:4120/api/v1/internal/events/hrp-employee-synced"},{"target":"mes","url":"http://127.0.0.1:4000/api/internal/events/hrp-employee-synced"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/hrp-employee-synced"},{"target":"ehs","url":"http://127.0.0.1:4150/api/v1/internal/events/hrp-employee-synced"}],"com.ax.hrp.department.synced.v1":[{"target":"amp","url":"http://127.0.0.1:4120/api/v1/internal/events/hrp-department-synced"},{"target":"pm","url":"http://127.0.0.1:3005/api/internal/events/hrp-department-synced"}]}'
    setsid nohup cargo run > "$LOG/$app.log" 2>&1 &
  )
  echo "[START] $app :$port (최초 실행 시 cargo 빌드로 기동이 지연될 수 있음)"
}
start_mother_rust ax-imp 4110
start_mother_rust ax-amp 4120
start_mother_rust ax-hrp 4130
REQUIRE_AUTH=true start_mother_rust ax-fpnmrp 4140

echo "=== [3/4] 모듈 API (4000, 4080, 4090, 4100, 4150, 8000) 기동 ==="
port_up 4000 || (cd "$ROOT/AX-MES/api" && PORT=4000 INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup npm run start:dev > "$LOG/mes-api.log" 2>&1 &)
port_up 4080 || (cd "$ROOT/AX-R&D/apps/api" && PORT=4080 INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}" setsid nohup node dist/main.js > "$LOG/rnd-api.log" 2>&1 &)
if ! port_up 4090; then
  (
    cd "$ROOT/AX-SCM/services"
    export PORT=4090 SCM_API_PORT=4090
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}"
    export INTERNAL_EVENT_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"
    setsid nohup cargo run --bin ax-scm-api > "$LOG/scm-api.log" 2>&1 &
  )
  echo "[START] ax-scm(Rust) :4090"
else
  echo "[SKIP] ax-scm :4090"
fi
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
if ! port_up 4151; then
  (
    cd "$ROOT/AX-EHS/services"
    export INGEST_PORT=4151 MQTT_BROKER_HOST=127.0.0.1 MQTT_BROKER_PORT=1883
    export DATABASE_URL="postgresql://${PG_USER}:${PG_PASS}@127.0.0.1:15432/${PG_DB}?options=-c%20search_path%3Dehs,public"
    setsid nohup cargo run --bin ax-ehs-ingest > "$LOG/ehs-ingest.log" 2>&1 &
  )
  echo "[START] ax-ehs-ingest(Rust IoT) :4151"
else
  echo "[SKIP] ax-ehs-ingest :4151"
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
start_standalone_web erp-web 5184 "$ROOT/AX-ERP/apps/erp-web"


# 기동 확인 — 모두 뜨면 바로 끝난다. Rust 재빌드를 고려해 최대 6분 기다린다.
ALL_PORTS="3000 3001 3002 3003 3004 3005 3006 3007 3008 3009 3010 3014 4000 4010 4020 4030 4040 4050 4060 4070 4080 4090 4100 4110 4120 4130 4140 4150 4151 5184 8000 1883 8080 8081 15432 16379"
for _ in $(seq 180); do
  MISSING=""
  for p in $ALL_PORTS; do port_up "$p" || MISSING="$MISSING :$p"; done
  for w in ax-erp-worker ax-wms-worker; do pgrep -x "$w" >/dev/null || MISSING="$MISSING $w"; done
  [ -z "$MISSING" ] && break
  sleep 2
done
if [ -z "$MISSING" ]; then echo "[OK] 전체 기동 완료"; else echo "[WARN] 미기동:$MISSING (로그: $LOG)"; fi
