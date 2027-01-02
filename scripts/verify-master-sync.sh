#!/usr/bin/env bash
# 전 모듈 기준정보 동기화 정합성 대사 스크립트(ADR-025 S-4 · SYNC-V7).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PG_CONTAINER="${PG_CONTAINER:-ax-postgres}"
PG_USER="${POSTGRES_USER:-greeme}"
PG_DB="${POSTGRES_DB:-axedp}"
PASS=0
FAIL=0

check_ge() {
  local label="$1" actual="$2" expected="$3"
  if [ "${actual:-0}" -ge "$expected" ]; then
    echo "[PASS] $label (actual=$actual >= $expected)"
    PASS=$((PASS + 1))
  else
    echo "[FAIL] $label (actual=${actual:-ERR}, expected>=$expected)"
    FAIL=$((FAIL + 1))
  fi
}

check_eq() {
  local label="$1" actual="$2" expected="$3"
  if [ "${actual:-ERR}" = "$expected" ]; then
    echo "[PASS] $label (actual=$actual)"
    PASS=$((PASS + 1))
  else
    echo "[FAIL] $label (actual=${actual:-ERR}, expected=$expected)"
    FAIL=$((FAIL + 1))
  fi
}

psql_val() {
  docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d "$PG_DB" -tAc "$1" 2>/dev/null | tr -d '[:space:]'
}

echo "=== [1/4] MDM Outbox Fan-Out 배달 잔여 건수 ==="
PENDING="$(psql_val "SELECT count(*) FROM mdm.outbox_deliveries WHERE status <> 'DELIVERED';")"
check_eq "mdm.outbox_deliveries 미완료 건수" "$PENDING" "0"

echo "=== [2/4] Golden Master 품목 3종 전 모듈 일치 대사 ==="
CODES="'PRD-E2E-001','SEMI-E2E-001','RM-E2E-001'"
check_ge "MDM (mdm.items)"           "$(psql_val "SELECT count(*) FROM mdm.items WHERE item_code IN ($CODES);")" 3
check_ge "WMS (wms.item_references)" "$(psql_val "SELECT count(*) FROM wms.item_references WHERE item_code IN ($CODES);")" 3
check_ge "ERP :4020 (erp.item_references)" "$(psql_val "SELECT count(*) FROM erp.item_references WHERE item_code IN ($CODES);")" 3
check_ge "QMS :4070 (qms.item_references)" "$(psql_val "SELECT count(*) FROM qms.item_references WHERE item_code IN ($CODES);")" 3
check_ge "CRM :4060 (crm.item_projections)" "$(psql_val "SELECT count(*) FROM crm.item_projections WHERE item_code IN ($CODES) AND company_code = 'AX';")" 3

check_ge "SCM :4090 (pg scm.item_references)" "$(psql_val "SELECT count(*) FROM scm.item_references WHERE item_code IN ($CODES) AND company_code = 'AX';")" 3

erp_proto_val() {
  docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d erp_proto -tAc "$1" 2>/dev/null | tr -d '[:space:]'
}
check_ge "ERP-Proto :8000 (pg erp_proto.material)" "$(erp_proto_val "SELECT count(*) FROM material WHERE code IN ($CODES);")" 3

check_ge "FPnMRP :3006 (pg ppmrp.Item)" "$(psql_val "SELECT count(*) FROM ppmrp.\"Item\" WHERE code IN ($CODES);")" 3

echo "=== [3/5] Golden Master 거래처(CUST-E2E-001) 전파 대사 ==="
check_ge "MDM (mdm.partners)"                  "$(psql_val "SELECT count(*) FROM mdm.partners WHERE partner_code = 'CUST-E2E-001' AND company_code = 'AX';")" 1
check_ge "ERP :4020 (erp.customers)"           "$(psql_val "SELECT count(*) FROM erp.customers WHERE customer_code = 'CUST-E2E-001' AND company_code = 'AX';")" 1
check_ge "CRM :4060 (crm.account_projections)" "$(psql_val "SELECT count(*) FROM crm.account_projections WHERE customer_code = 'CUST-E2E-001' AND company_code = 'AX';")" 1
check_ge "CRM :4060 (crm.contacts 기본담당자)"  "$(psql_val "SELECT count(*) FROM crm.contacts WHERE email = 'buyer@hanbit-elec.example' AND company_code = 'AX';")" 1
check_ge "전사 고객 ID 통일 (MDM=ERP=CRM)"      "$(psql_val "SELECT count(*) FROM mdm.partners p JOIN erp.customers c ON c.id = p.id JOIN crm.account_projections a ON a.erp_customer_id = p.id AND a.company_code = p.company_code WHERE p.partner_code = 'CUST-E2E-001' AND p.company_code = 'AX';")" 1

echo "=== [3b] 표준 기준정보 확장 대사 (MASTER_DATA_STANDARD v1) ==="
MES_DB="${MES_DB:-mes_db}"
mes_val() {
  docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d "$MES_DB" -tAc "$1" 2>/dev/null | tr -d '[:space:]'
}
check_ge "MES :4000 (Item 품목코드)" "$(mes_val "SELECT count(*) FROM \"Item\" WHERE \"itemCode\" IN ($CODES) AND \"isActive\";")" 3
check_ge "MES :4000 (Item.mdmItemId 이중 키 = MDM id)" "$(mes_val "SELECT count(*) FROM \"Item\" WHERE \"itemCode\" IN ($CODES) AND \"mdmItemId\" IS NOT NULL;")" 3
check_ge "MES :4000 (MDM EBOM 수신 Bom)" "$(mes_val "SELECT count(*) FROM \"Bom\" b JOIN \"Item\" i ON i.id = b.\"parentItemId\" WHERE i.\"itemCode\" = 'PRD-E2E-001';")" 1
check_ge "FPnMRP :3006 (Partner 고객·공급사)" "$(psql_val "SELECT count(*) FROM ppmrp.\"Partner\" WHERE code IN ('CUST-E2E-001','VEND-E2E-001');")" 2
check_ge "FPnMRP :3006 (BomLine PRD-E2E-001 전개)" "$(psql_val "SELECT count(*) FROM ppmrp.\"BomLine\" b JOIN ppmrp.\"Item\" p ON p.id = b.\"parentItemId\" WHERE p.code = 'PRD-E2E-001';")" 2
check_ge "MDM (공급사 VEND-E2E-001 VENDOR 역할)" "$(psql_val "SELECT count(*) FROM mdm.partners p JOIN mdm.partner_roles r ON r.partner_id = p.id AND r.role = 'VENDOR' WHERE p.partner_code = 'VEND-E2E-001';")" 1
check_ge "PLM→MDM 위임 (source_system=PLM 품목)" "$(psql_val "SELECT count(*) FROM mdm.items WHERE source_system = 'PLM';")" 1
check_ge "QMS :4070 (partner_references 고객·공급사)" "$(psql_val "SELECT count(*) FROM qms.partner_references WHERE partner_code IN ('CUST-E2E-001','VEND-E2E-001') AND company_code = 'AX';")" 2
check_ge "FPnMRP :3006 (Partner.mdmPartnerId = MDM id)" "$(psql_val "SELECT count(*) FROM ppmrp.\"Partner\" f JOIN mdm.partners p ON p.id::text = f.\"mdmPartnerId\" WHERE f.code IN ('CUST-E2E-001','VEND-E2E-001');")" 2
check_ge "MDM 조직 마스터 (AX/P01 ACTIVE)" "$(psql_val "SELECT count(*) FROM mdm.plants WHERE company_code = 'AX' AND plant_code = 'P01' AND status = 'ACTIVE';")" 1
check_ge "FPnMRP :3006 (Site P01 ← org.updated)" "$(psql_val "SELECT count(*) FROM ppmrp.\"Site\" WHERE code = 'P01' AND \"companyCode\" = 'AX' AND \"mdmVersion\" IS NOT NULL;")" 1
# 회사코드 표준(STD-ARC-11): 기준정보 원장·참조 테이블에 AX 외 값이 없어야 한다.
check_eq "회사코드 표준 AX 준수 (mdm·erp·plm·qms·crm 기준정보)" "$(psql_val "SELECT count(*) FROM (
  SELECT company_code FROM mdm.items UNION ALL SELECT company_code FROM mdm.partners UNION ALL SELECT company_code FROM mdm.boms
  UNION ALL SELECT company_code FROM erp.customers WHERE customer_code NOT LIKE 'DEMO-%' UNION ALL SELECT company_code FROM plm.products
  UNION ALL SELECT company_code FROM qms.item_references UNION ALL SELECT company_code FROM qms.inspection_specifications
  UNION ALL SELECT company_code FROM crm.account_projections) t WHERE company_code <> 'AX';")" "0"

echo "=== [4/5] Phase 2 창고(WMS→ERP)·공정자원(MES→FPnMRP) 대사 ==="
WH_CODES="'WH-FG-01','WH-RM-01'"
check_ge "ERP :4020 (erp.warehouse_references)" "$(psql_val "SELECT count(*) FROM erp.warehouse_references WHERE warehouse_code IN ($WH_CODES);")" 2
check_ge "ERP-Proto :8000 (pg erp_proto.warehouse)" "$(erp_proto_val "SELECT count(*) FROM warehouse WHERE code IN ($WH_CODES);")" 2
check_ge "FPnMRP :3006 (pg ppmrp.ProductionLine)" "$(psql_val "SELECT count(*) FROM ppmrp.\"ProductionLine\" WHERE code IN ('WC-SMT-01','WC-ASSY-01');")" 2
check_ge "FPnMRP :3006 (pg ppmrp.Facility)"       "$(psql_val "SELECT count(*) FROM ppmrp.\"Facility\" WHERE code IN ('MC-SMT-01','MC-ASSY-01');")" 2

REDIS_LEN="$(docker exec ax-redis redis-cli XLEN ax:events:mdm 2>/dev/null | tr -d '[:space:]' || echo 0)"
check_ge "Redis Streams (ax:events:mdm XLEN)" "$REDIS_LEN" 1

echo "=== [2단계] HRP(SSOT)→AMP·MES 인사·조직, R&D 회사코드 ==="
EMPS="'EMP-E2E-001','EMP-E2E-002','EMP-E2E-003','EMP-E2E-004'"
DEPTS="'PROD-01','SALES-01','CS-01','QA-01'"
check_ge "HRP :4130 (hrp.employees AX)"      "$(psql_val "SELECT count(*) FROM hrp.employees WHERE emp_no IN ($EMPS) AND company_code = 'AX';")" 4
check_ge "HRP :4130 (hrp.departments AX)"    "$(psql_val "SELECT count(*) FROM hrp.departments WHERE dept_code IN ($DEPTS) AND company_code = 'AX';")" 4
check_ge "AMP :4120 (amp.hr_user_sync ← employee.synced)" "$(psql_val "SELECT count(*) FROM amp.hr_user_sync WHERE emp_no IN ($EMPS) AND company_code = 'AX' AND source_version > 0;")" 4
check_ge "AMP :4120 (amp.hr_dept_sync ← department.synced)" "$(psql_val "SELECT count(*) FROM amp.hr_dept_sync WHERE dept_code IN ($DEPTS) AND source_version > 0;")" 4
check_ge "MES :4000 (Operator ← employee.synced)" "$(mes_val "SELECT count(*) FROM \"Operator\" WHERE \"employeeNo\" IN ($EMPS);")" 4
check_eq "R&D :4080 (axplatform 회사코드 AX 준수)" "$(docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d axplatform -tAc "SELECT count(*) FROM public.users WHERE company_code <> 'AX';" 2>/dev/null | tr -d '[:space:]')" "0"

echo "=== [3단계] QMS↔MES(G10)·R&D·PM·EIS 표준 연계 및 중형 E2E 샘플 대사 ==="
rnd_val() {
  docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d axplatform -tAc "$1" 2>/dev/null | tr -d '[:space:]'
}
check_ge "QMS :4070 (qms.defect_catalog_items DEFECT)" "$(psql_val "SELECT count(*) FROM qms.defect_catalog_items WHERE company_code = 'AX' AND kind = 'DEFECT' AND active = true;")" 6
check_ge "QMS :4070 (qms.characteristic_catalog_items)" "$(psql_val "SELECT count(*) FROM qms.characteristic_catalog_items WHERE company_code = 'AX' AND status = 'ACTIVE';")" 5
check_ge "MES :4000 (mes_defect_code_refs ← QMS G10)" "$(mes_val "SELECT count(*) FROM mes_defect_code_refs WHERE company_code = 'AX' AND status = 'ACTIVE';")" 6
check_ge "MES :4000 (mes_characteristic_code_refs ← QMS G10)" "$(mes_val "SELECT count(*) FROM mes_characteristic_code_refs WHERE company_code = 'AX' AND status = 'ACTIVE';")" 5
check_ge "R&D :4080 (mdm_item_references E2E 품목)" "$(rnd_val "SELECT count(*) FROM public.mdm_item_references WHERE item_code LIKE '%-E2E-%' AND company_code = 'AX';")" 18
check_ge "R&D :4080 (mdm_partner_references E2E 거래처)" "$(rnd_val "SELECT count(*) FROM public.mdm_partner_references WHERE partner_code LIKE '%-E2E-%' AND company_code = 'AX';")" 9
check_ge "SCM :4090 (pg scm.item_references E2E 품목)" "$(psql_val "SELECT count(*) FROM scm.item_references WHERE item_code LIKE '%-E2E-%' AND company_code = 'AX';")" 18
check_ge "SCM :4090 (pg scm.partner_references E2E 거래처)" "$(psql_val "SELECT count(*) FROM scm.partner_references WHERE partner_code LIKE '%-E2E-%' AND company_code = 'AX';")" 9
check_ge "PM :3005 (pg pm.pm_item_references E2E 품목)" "$(psql_val "SELECT count(*) FROM pm.pm_item_references WHERE item_code LIKE '%-E2E-%' AND company_code = 'AX';")" 18
check_ge "PM :3005 (pg pm.pm_hr_references HRP 부서·사원)" "$(psql_val "SELECT count(*) FROM pm.pm_hr_references WHERE company_code = 'AX';")" 19
check_ge "EIS :4100 (eis.dim_plant AX 사업장)" "$(psql_val "SELECT count(*) FROM eis.dim_plant WHERE company_code = 'AX' AND plant_code IN ('P01','P02');")" 2
check_ge "EIS :4100 (eis.dim_product E2E 품목)" "$(psql_val "SELECT count(*) FROM eis.dim_product WHERE product_code LIKE '%-E2E-%' AND company_code = 'AX';")" 18
check_ge "EIS :4100 (eis.dim_customer E2E 거래처)" "$(psql_val "SELECT count(*) FROM eis.dim_customer WHERE customer_code LIKE '%-E2E-%' AND company_code = 'AX';")" 9
check_ge "EHS :4150 (ehs.plant_projections AX 사업장)" "$(psql_val "SELECT count(*) FROM ehs.plant_projections WHERE company_code = 'AX' AND plant_code IN ('P01','P02');")" 2
check_ge "EHS :4150 (ehs.item_projections E2E 품목)" "$(psql_val "SELECT count(*) FROM ehs.item_projections WHERE item_code LIKE '%-E2E-%' AND company_code = 'AX';")" 18
check_ge "EHS :4150 (ehs.partner_projections E2E 거래처)" "$(psql_val "SELECT count(*) FROM ehs.partner_projections WHERE partner_code LIKE '%-E2E-%' AND company_code = 'AX';")" 9
check_ge "EHS :4150 (ehs.employee_projections E2E 사원)" "$(psql_val "SELECT count(*) FROM ehs.employee_projections WHERE emp_no LIKE 'EMP-E2E-%' AND company_code = 'AX';")" 12
check_ge "E2E 중형 샘플 — MDM 품목" "$(psql_val "SELECT count(*) FROM mdm.items WHERE item_code LIKE '%-E2E-%' AND company_code = 'AX';")" 18
check_ge "E2E 중형 샘플 — MDM 거래처" "$(psql_val "SELECT count(*) FROM mdm.partners WHERE partner_code LIKE '%-E2E-%' AND company_code = 'AX';")" 9
check_ge "E2E 중형 샘플 — MDM EBOM" "$(psql_val "SELECT count(*) FROM mdm.boms WHERE company_code = 'AX';")" 6
check_ge "E2E 중형 샘플 — WMS 창고" "$(psql_val "SELECT count(*) FROM wms.warehouses WHERE code IN ('WH-FG-01','WH-RM-01','WH-SF-01','WH-QA-01');")" 4
check_ge "E2E 중형 샘플 — FPnMRP 라인" "$(psql_val "SELECT count(*) FROM ppmrp.\"ProductionLine\" WHERE code IN ('WC-SMT-01','WC-ASSY-01','WC-TEST-01','WC-PACK-01');")" 4
check_ge "E2E 중형 샘플 — HRP 부서" "$(psql_val "SELECT count(*) FROM hrp.departments WHERE company_code = 'AX';")" 7
check_ge "E2E 중형 샘플 — HRP 사원" "$(psql_val "SELECT count(*) FROM hrp.employees WHERE emp_no LIKE 'EMP-E2E-%' AND company_code = 'AX';")" 12
check_ge "E2E 중형 샘플 — ERP-Proto 고객(pg)" "$(erp_proto_val "SELECT count(*) FROM customer WHERE code LIKE 'CUST-E2E-%';")" 4
check_ge "E2E 중형 샘플 — ERP-Proto 공급사(pg)" "$(erp_proto_val "SELECT count(*) FROM vendor WHERE code LIKE 'VEND-E2E-%';")" 5

echo "=== [5/5] 요약 ==="
echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
