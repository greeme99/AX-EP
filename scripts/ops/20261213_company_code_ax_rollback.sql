-- 20261213_company_code_ax.sql 롤백: ops_backup.cc20261213 의 원래 회사코드로 복원한다.
\set ON_ERROR_STOP on
BEGIN;
UPDATE crm.leads t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='crm.leads' AND t.id::text = b.pk->>'id';
UPDATE plm.engineering_changes t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='plm.engineering_changes' AND t.id::text = b.pk->>'id';
UPDATE plm.engineering_documents t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='plm.engineering_documents' AND t.id::text = b.pk->>'id';
UPDATE plm.part_compliance t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='plm.part_compliance' AND t.id::text = b.pk->>'id';
UPDATE plm.products t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='plm.products' AND t.id::text = b.pk->>'id';
UPDATE qms.actor_directory t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='qms.actor_directory' AND t.company_code='AX' AND t.actor_id::text = b.pk->>'actor_id';
UPDATE qms.assistant_exchanges t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='qms.assistant_exchanges' AND t.id::text = b.pk->>'id';
UPDATE qms.inspection_specifications t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='qms.inspection_specifications' AND t.id::text = b.pk->>'id';
UPDATE qms.nonconformances t SET company_code = b.old_company_code FROM ops_backup.cc20261213 b WHERE b.tbl='qms.nonconformances' AND t.id::text = b.pk->>'id';
COMMIT;
