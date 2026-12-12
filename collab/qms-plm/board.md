# 작업 보드 (QMS ↔ PLM)

착수 전에 행을 잡고(담당·잡은 파일), 끝나면 상태와 검증을 적는다. "잡은 파일"은 잠금이다.

| ID | 작업 | 담당 | 상태 | 잡은 파일 | 검증·비고 |
|---|---|---|---|---|---|
| B-01 | QMS PLM 어댑터를 PLM 실제 계약으로 전환(DEC-QP-001 §3) | Claude | 완료(2026-12-03, reference E2E 5/5) | `apps/qms/src/plm/*`, `tests/e2e/mock-plm.mjs`, `tests/e2e/reference-e2e.mjs` | reference E2E 재통과 |
| B-02 | Keycloak `svc-qms-plm` 클라이언트·`site_ids`/`project_ids` 매퍼 시드 스크립트 | Codex | DONE (2026-12-07) | `AX-Platform/platform/infra/keycloak/seed-qms-plm-client.sh`, `tests/h08-g23-real-keycloak-e2e.mjs` | 실 Keycloak(`:8081`) 시드 및 `plm:viewer` 관통 7/7 PASS |
| B-03 | 관통 시험: 실 PLM API + QMS 4071 | Codex → Claude(승계) | 완료(2026-12-03, 7/7) | `collab/qms-plm/tests/b03-e2e.mjs` | 실 AX-PLM(OIDC·임시 SQLite)+QMS 4072, 시험용 IdP. 발견 F-01(PLM 검색 project 범위 불일치) → REQ-QP-001 R9, QMS 임시 제외. 실 Keycloak은 B-02 |
| B-04 | PLM 2단계 요청(회사-사업장, part 수명 상태, 서비스 project 범위, 유효 리비전 조회 등) | Claude 요청 / Codex | DONE (2026-12-06; 2026-12-04 DEC-QP-002 판정 후 정본 구현) | `requests/REQ-QP-001-master-data.md`, `decisions/DEC-QP-002-master-data-phase2.md`, `AX-Platform/platform/apps/plm/src/products/*` | 전 항목(R1~R9) 회신 완료, Platform PLM 정본 R2(`OBSOLETE`)·R3(`asOf`)·R6(`productGroup`) 구현 및 실 Keycloak 관통 7/7 PASS(구현은 AX-Platform `bpc/qms-p10-continue` 브랜치, main 미병합). DEC-QP-002 Rev.1(2026-12-12)로 정본 기준 재판정. 후속: DEC-QP-003(R4 특별특성 모델, 미착수) |
| B-05 | AX-PLM 미커밋 35개 파일 소유자·커밋 여부 확인 | 사용자 | 완료(2026-12-03 사용자 확인: mkharry에 커밋 진행) | — | 소분할 커밋, 비밀값 검사 후 push |
| B-06 | R9 project 검색 범위 누락 차단 | Codex | 완료(2026-12-04) | AX-PLM/apps/api/src/axplm/main.py, AX-PLM/apps/api/tests/test_search.py, AX-PLM/domains/core/checklist.md, AX-PLM/domains/core/context-notes.md | 검색 5/5·API 31/31; `f0c3e5f` push 완료 |
| B-07 | DEC-QP-002 Codex 검토 및 R5 Event Schema 차이 확인 | Codex | 완료(2026-12-04, 승인·후속 기록) | `decisions/DEC-QP-002-master-data-phase2.md`, `AX-PLM/domains/core/context-notes.md` | R1–R8 승인. O2 전 Claude/Platform이 중앙 이벤트 정본 정합 필요 |
