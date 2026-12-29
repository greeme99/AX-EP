#!/usr/bin/env bash
# 전사 E2E 6대 비즈니스 시나리오(C1~C6) 통합 관통 테스트 러너(ADR-022 P-B5 · ADR-025).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLATFORM_DIR="$ROOT/AX-Platform/platform"
PG_CONTAINER="${PG_CONTAINER:-ax-postgres}"
PG_USER="${POSTGRES_USER:-greeme}"
PG_DB="${POSTGRES_DB:-axedp}"
INTERNAL_SECRET="${INTERNAL_EVENT_SECRET:-ax-internal-dev-secret}"

PASS=0
FAIL=0

pass() { echo "  [PASS] $1"; PASS=$((PASS + 1)); }
fail() { echo "  [FAIL] $1"; FAIL=$((FAIL + 1)); }

psql_val() {
  docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d "$PG_DB" -tAc "$1" 2>/dev/null | tr -d '[:space:]'
}

echo "================================================================"
echo " AX-EP E2E 비즈니스 시나리오(C1~C6) 통합 관통 테스트"
echo "================================================================"

echo "=== [Pre] 기준정보 동기화 정합성 선행 확인 ==="
if "$ROOT/scripts/verify-master-sync.sh" >/dev/null; then
  pass "전 모듈 7대 기준정보 대사 (verify-master-sync.sh)"
else
  fail "기준정보 대사 실패 — seed-golden-master.sh 선행 필요"
fi

# Keycloak 관리자 토큰 발급 (ax-e2e-cli / dev.admin)
TOKEN="$(curl -sS -X POST "http://localhost:8081/realms/ax-enterprise/protocol/openid-connect/token" \
  -d "grant_type=password" -d "client_id=ax-e2e-cli" -d "scope=openid profile email ax-claims" \
  -d "username=${AX_E2E_USER:-dev.admin}" -d "password=${AX_E2E_PASSWORD:?Set AX_E2E_PASSWORD}" \
  | python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null || true)"
if [ -n "$TOKEN" ]; then
  pass "Keycloak OIDC 토큰 발급 (dev.admin)"
else
  fail "Keycloak OIDC 토큰 발급 실패"
  exit 1
fi

# Golden Master ID 조회 (SSOT API)
ITEM_ID="$(curl -sf -H "Authorization: Bearer $TOKEN" "http://127.0.0.1:4010/api/v1/items?q=PRD-E2E-001" \
  | python3 -c "import sys,json; xs=json.load(sys.stdin).get('items',[]); print(next((x['id'] for x in xs if x['itemCode']=='PRD-E2E-001'),''))")"
CUST_ID="$(curl -sf -H "Authorization: Bearer $TOKEN" "http://127.0.0.1:4020/api/v1/customers?q=CUST-E2E-001" \
  | python3 -c "import sys,json; xs=json.load(sys.stdin).get('items',[]); print(next((x['id'] for x in xs if x['customerCode']=='CUST-E2E-001'),''))")"

if [ -n "$ITEM_ID" ] && [ -n "$CUST_ID" ]; then
  pass "Golden Master 조회 (PRD-E2E-001=$ITEM_ID, CUST-E2E-001=$CUST_ID)"
else
  fail "Golden Master ID 조회 실패 (ITEM_ID=$ITEM_ID, CUST_ID=$CUST_ID)"
  exit 1
fi

RUN_TAG="$(date +%Y%m%d%H%M%S)"

echo ""
echo "=== [C1] Order-to-Cash (ERP 수주 생성→확정 → WMS 출하지시 + CRM 타임라인) ==="
SO_RESP="$(curl -sS -X POST "http://127.0.0.1:4020/api/v1/sales-orders" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: e2e-c1-so-$RUN_TAG" \
  -d "{\"customerId\":\"$CUST_ID\",\"customerPoNo\":\"PO-E2E-$RUN_TAG\",\"companyCode\":\"AX\",\"currency\":\"KRW\",\"lines\":[{\"lineNo\":1,\"itemId\":\"$ITEM_ID\",\"quantity\":\"10\",\"uom\":\"EA\",\"unitPrice\":\"50000\"}]}")"
SO_ID="$(printf '%s' "$SO_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null || true)"
if [ -n "$SO_ID" ]; then
  pass "C1-1 ERP 수주 생성 (DRAFT, id=$SO_ID)"
else
  fail "C1-1 ERP 수주 생성 실패: $SO_RESP"
fi

if [ -n "$SO_ID" ]; then
  CONF_CODE="$(curl -sS -o /tmp/c1_confirm.json -w '%{http_code}' -X POST "http://127.0.0.1:4020/api/v1/sales-orders/$SO_ID/confirm" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: e2e-c1-conf-$RUN_TAG" \
    -d '{"warehouseCode":"WH-FG-01"}')"
  if [ "$CONF_CODE" = "200" ] || [ "$CONF_CODE" = "201" ]; then
    pass "C1-2 ERP 수주 확정 + 출하지시 발행 (HTTP $CONF_CODE)"
  else
    fail "C1-2 ERP 수주 확정 실패 (HTTP $CONF_CODE): $(cat /tmp/c1_confirm.json)"
  fi

  sleep 4
  WMS_OB="$(psql_val "SELECT count(*) FROM wms.outbound_orders WHERE sales_order_id = '$SO_ID'::uuid;")"
  if [ "${WMS_OB:-0}" -ge 1 ]; then
    pass "C1-3 WMS OutboundOrder 자동 수신 (sales_order_id=$SO_ID)"
  else
    fail "C1-3 WMS OutboundOrder 미수신 (count=${WMS_OB:-0})"
  fi
fi

echo ""
echo "=== [C2] Procure-to-Pay 기반 검증 (MDM→ERP/ERP-Proto/WMS 창고·공급사·원자재 정합) ==="
PROTO_HEALTH="$(curl -sf http://127.0.0.1:8000/health | python3 -c "import sys,json; print(json.load(sys.stdin).get('status',''))" 2>/dev/null || true)"
ERP_WH="$(psql_val "SELECT count(*) FROM erp.warehouse_references WHERE warehouse_code IN ('WH-RM-01','WH-FG-01');")"
if [ "$PROTO_HEALTH" = "ok" ] && [ "${ERP_WH:-0}" -ge 2 ]; then
  pass "C2-1 ERP-Proto(:8000) 정상 + ERP(:4020) 창고 참조 2종 일치"
else
  fail "C2-1 실패 (proto=$PROTO_HEALTH, erp_wh=${ERP_WH:-0})"
fi

echo ""
echo "=== [C3] Design-to-Release (PLM→MDM EBOM 위임 → 멀티 타깃 Fan-Out) ==="
BOM_CODE="$(curl -sS -o /tmp/c3_bom.json -w '%{http_code}' -X POST "http://127.0.0.1:4010/api/v1/internal/plm/bom-projection" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: e2e-c3-bom-$RUN_TAG" \
  -d "{\"parentItemCode\":\"PRD-E2E-001\",\"version\":\"2\",\"effectiveFrom\":\"2026-12-06\",\"companyCode\":\"AX\",\"lines\":[{\"sequence\":10,\"componentItemCode\":\"SEMI-E2E-001\",\"quantity\":\"1\",\"scrapRate\":\"0\"},{\"sequence\":20,\"componentItemCode\":\"RM-E2E-001\",\"quantity\":\"3\",\"scrapRate\":\"0.02\"}]}")"
if [ "$BOM_CODE" = "200" ] || [ "$BOM_CODE" = "201" ]; then
  pass "C3-1 PLM→MDM EBOM v2 위임 투영 + mdm.bom.released.v1 발행 (HTTP $BOM_CODE)"
else
  fail "C3-1 PLM→MDM EBOM 위임 실패 (HTTP $BOM_CODE): $(cat /tmp/c3_bom.json)"
fi
sleep 4
DELIV_PENDING="$(psql_val "SELECT count(*) FROM mdm.outbox_deliveries WHERE status <> 'DELIVERED';")"
if [ "${DELIV_PENDING:-99}" = "0" ]; then
  pass "C3-2 MDM Outbox Fan-Out 전 타깃 배달 완료 (pending=0)"
else
  fail "C3-2 MDM Outbox 미완료 배달 잔여 (pending=${DELIV_PENDING:-ERR})"
fi

echo ""
echo "=== [C4] Plan-to-Produce (SCM S&OP 승인 + MES→FPnMRP 실적 멱등 반영) ==="
SOP_CODE="$(curl -sS -o /tmp/c4_sop.json -w '%{http_code}' -X POST "http://127.0.0.1:4090/api/v1/sop/approve" \
  -H "Content-Type: application/json" \
  -d "{\"cycle\":\"2026-W50\",\"approvedBy\":\"dev.admin\",\"items\":[{\"itemCode\":\"PRD-E2E-001\",\"quantity\":100,\"weekStart\":\"2026-12-07\"}]}")"
if [ "$SOP_CODE" = "200" ] || [ "$SOP_CODE" = "201" ]; then
  pass "C4-1 SCM S&OP 승인 발행 (HTTP $SOP_CODE)"
else
  fail "C4-1 SCM S&OP 승인 실패 (HTTP $SOP_CODE)"
fi

EV_C4_ID="$(python3 -c 'import uuid; print(uuid.uuid4())')"
C4_PAYLOAD="{\"specversion\":\"1.0\",\"id\":\"$EV_C4_ID\",\"source\":\"/domains/mes\",\"type\":\"com.ax.mes.production-result.recorded.v1\",\"time\":\"2026-12-06T03:00:00Z\",\"datacontenttype\":\"application/json\",\"data\":{\"id\":\"$EV_C4_ID\",\"workOrderId\":\"WO-E2E-$RUN_TAG\",\"operationId\":\"OP-10\",\"itemId\":\"$ITEM_ID\",\"workCenterCode\":\"WC-SMT-01\",\"goodQty\":\"50\",\"defectQty\":\"0\",\"reportedAt\":\"2026-12-06T03:00:00Z\"}}"
C4_R1="$(curl -sS -X POST "http://127.0.0.1:3006/api/internal/events/mes-production-result" -H "Content-Type: application/json" -d "$C4_PAYLOAD")"
C4_R2="$(curl -sS -X POST "http://127.0.0.1:3006/api/internal/events/mes-production-result" -H "Content-Type: application/json" -d "$C4_PAYLOAD")"
if printf '%s' "$C4_R1" | grep -q '"APPLIED"' && printf '%s' "$C4_R2" | grep -q '"DUPLICATE"'; then
  pass "C4-2 MES→FPnMRP 생산실적 반영 + 멱등 중복 차단 확인"
else
  fail "C4-2 MES→FPnMRP 실적 반영 불일치 (r1=$C4_R1, r2=$C4_R2)"
fi

echo ""
echo "=== [C5] Lead-to-Order / Customer 360 (MDM→ERP→CRM 연쇄 타임라인) ==="
CRM_TL="$(psql_val "SELECT count(*) FROM crm.timeline_entries WHERE erp_customer_id = '$CUST_ID'::uuid AND source_id = '$SO_ID';")"
if [ "${CRM_TL:-0}" -ge 1 ]; then
  pass "C5-1 CRM Customer 360 타임라인에 C1 수주 확정 자동 반영 (count=$CRM_TL)"
else
  fail "C5-1 CRM 타임라인 미반영 (count=${CRM_TL:-0})"
fi

echo ""
echo "=== [C6] Quality-to-Resolution (MES 불량 + CRM 클레임 → QMS 멱등 수신) ==="
EV_Q1="$(python3 -c 'import uuid; print(uuid.uuid4())')"
Q1_CODE="$(curl -sS -o /tmp/c6_q1.json -w '%{http_code}' -X POST "http://127.0.0.1:4070/api/v1/internal/events/mes-production-result" \
  -H "Content-Type: application/json" \
  -d "{\"specversion\":\"1.0\",\"id\":\"$EV_Q1\",\"source\":\"/domains/mes\",\"type\":\"com.ax.mes.production-result.recorded.v1\",\"time\":\"2026-12-06T03:05:00Z\",\"datacontenttype\":\"application/json\",\"data\":{\"operationId\":\"OP-E2E-$RUN_TAG\",\"itemId\":\"$ITEM_ID\",\"defectQty\":2}}")"
EV_Q2="$(python3 -c 'import uuid; print(uuid.uuid4())')"
Q2_CODE="$(curl -sS -o /tmp/c6_q2.json -w '%{http_code}' -X POST "http://127.0.0.1:4070/api/v1/internal/events/crm-customer-claim" \
  -H "Content-Type: application/json" \
  -d "{\"specversion\":\"1.0\",\"id\":\"$EV_Q2\",\"source\":\"/domains/crm\",\"type\":\"com.ax.crm.customer-claim.received.v1\",\"time\":\"2026-12-06T03:06:00Z\",\"datacontenttype\":\"application/json\",\"data\":{\"claimId\":\"CLM-E2E-$RUN_TAG\",\"erpCustomerId\":\"$CUST_ID\",\"productId\":\"$ITEM_ID\"}}")"
if [ "$Q1_CODE" = "200" ] && [ "$Q2_CODE" = "200" ]; then
  pass "C6-1 QMS 공정불량 NCR 트리거 + 고객클레임 Case 트리거 수신 (HTTP 200/200)"
else
  fail "C6-1 QMS 이벤트 수신 실패 (q1=$Q1_CODE, q2=$Q2_CODE)"
fi

ARCHIVE_CNT="$(psql_val "SELECT count(*) FROM archive.event_logs;" || echo 0)"
if [ "${ARCHIVE_CNT:-0}" -ge 1 ]; then
  pass "Event Archive(:4050) 전사 이벤트 축적 확인 (rows=$ARCHIVE_CNT)"
else
  echo "  [INFO] Event Archive 테이블 미초기화 또는 0건 (archive_cnt=${ARCHIVE_CNT:-0})"
fi

echo ""
echo "================================================================"
echo " E2E C1~C6 관통 테스트 결과: PASS=$PASS FAIL=$FAIL"
echo "================================================================"
[ "$FAIL" -eq 0 ]
