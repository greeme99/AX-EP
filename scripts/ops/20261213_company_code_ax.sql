-- 개발 DB(axedp) 회사코드 표준화: 1000/C200 → AX (STD-ARC-11, 사용자 승인 2026-12-13).
-- 운영 DB 실행 금지. 감사로그(*.audit_logs)는 불변 이력이라 제외한다.
-- 백업: ops_backup.cc20261213 에 (table, pk_json, old company_code) 보존. 롤백은 20261213_company_code_ax_rollback.sql.
\set ON_ERROR_STOP on
BEGIN;
CREATE SCHEMA IF NOT EXISTS ops_backup;
CREATE TABLE IF NOT EXISTS ops_backup.cc20261213 (
  tbl text NOT NULL, pk jsonb NOT NULL, old_company_code text NOT NULL, backed_up_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO ops_backup.cc20261213 (tbl, pk, old_company_code)
SELECT 'crm.leads', jsonb_build_object('id', id::text), company_code FROM crm.leads WHERE company_code <> 'AX'
UNION ALL SELECT 'plm.engineering_changes', jsonb_build_object('id', id::text), company_code FROM plm.engineering_changes WHERE company_code <> 'AX'
UNION ALL SELECT 'plm.engineering_documents', jsonb_build_object('id', id::text), company_code FROM plm.engineering_documents WHERE company_code <> 'AX'
UNION ALL SELECT 'plm.part_compliance', jsonb_build_object('id', id::text), company_code FROM plm.part_compliance WHERE company_code <> 'AX'
UNION ALL SELECT 'plm.products', jsonb_build_object('id', id::text), company_code FROM plm.products WHERE company_code <> 'AX'
UNION ALL SELECT 'qms.actor_directory', jsonb_build_object('actor_id', actor_id::text), company_code FROM qms.actor_directory WHERE company_code <> 'AX'
UNION ALL SELECT 'qms.assistant_exchanges', jsonb_build_object('id', id::text), company_code FROM qms.assistant_exchanges WHERE company_code <> 'AX'
UNION ALL SELECT 'qms.inspection_specifications', jsonb_build_object('id', id::text), company_code FROM qms.inspection_specifications WHERE company_code <> 'AX'
UNION ALL SELECT 'qms.nonconformances', jsonb_build_object('id', id::text), company_code FROM qms.nonconformances WHERE company_code <> 'AX';

UPDATE crm.leads SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE plm.engineering_changes SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE plm.engineering_documents SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE plm.part_compliance SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE plm.products SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE qms.actor_directory SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE qms.assistant_exchanges SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE qms.inspection_specifications SET company_code = 'AX' WHERE company_code <> 'AX';
UPDATE qms.nonconformances SET company_code = 'AX' WHERE company_code <> 'AX';
SELECT tbl, old_company_code, count(*) FROM ops_backup.cc20261213 GROUP BY 1,2 ORDER BY 1;
COMMIT;
