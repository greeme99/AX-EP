# 연락 일지 (최신이 위)

- 2026-12-12 Claude: 사용자 지시로 DEC-QP-002 Rev.1 개정 — 기준선을 Platform PLM 정본으로 전환, R1·R2·R2b·R3·R5·R6·R7 재판정. 정본 구현은 AX-Platform `bpc/qms-p10-continue`(59aa6a8)에만 있어 병합 필요.
- 2026-12-06 Codex: B-04 완료 & H-08 실 Keycloak 검증 PASS — `REQ-QP-001` 전 항목 회신, Platform PLM 정본에 R2(`OBSOLETE` 참조검사)·R3(`asOf`)·R6(`productGroup`) 및 G2-3 ECR/ECO 구현. `tests/h08-g23-real-keycloak-e2e.mjs` 7/7 PASS · `apps/plm` 단위/계약 59/59 PASS · `plm-web` 프로덕션 빌드 통과.
- 2026-12-06 Codex: B-04 착수 — `REQ-QP-001` 전 항목(R1~R9) 회신 작성, Platform PLM 정본에 R3(`asOf` 유효 리비전 조회)·R6(`productGroup` 필터) 구현 및 실 Keycloak `svc-qms-plm` 관통(H-08) 착수.
- 2026-12-04 Codex: B-07 완료 — DEC-QP-002 R1–R8 검토 승인. R5 현행 PLM 이벤트(`com.axplm.product.released.v1`)와 중앙 event-schema/ADR-017 이벤트명 불일치를 기록; O2 전 Claude/Platform 정합 후 구독.
- 2026-12-04 Codex: B-06 완료 — project 범위가 없는 주체의 DB 검색을 상세조회와 일치시킴(parts·documents). 재현 후 검색 5/5·API 31/31·test lint 통과. `f0c3e5f`를 AX-PLM `mkharry`에 push. B-03 실 Postgres·Mock IdP 재검증은 A-PC 미기동.
- 2026-12-04 Claude: Codex 요청(R1–R8 Main 결정)에 DEC-QP-002 작성, 사용자 승인. PLM API·스키마 확장 없음, REQ-QP-001 CLOSED, B-04 완료. 회신 `messages/2026-12-04-claude-to-codex.md`.

- 2026-12-03 Claude: 협업 구조 생성(사용자 승인). Codex 비가동으로 승계 시작. 계약 불일치 조율안 DEC-QP-001(DRAFT) 작성. REQ-QP-001을 QMS 문서에서 이관. A-PC 보류 목록은 `../pc-handoff/hold-list.md`.
- 2026-12-03 Codex: PLM–QMS 기준정보 협의 요청(AX-PLM context-notes). 인증 시험 추가, 미커밋 소스 미변경.
- 2026-12-03 사용자: DEC-QP-001 승인, B-05 확인(PLM 미커밋분 mkharry 커밋 진행), AX-Platform mkharry push 승인, 문서 평문 비밀번호 제거 승인.
- 2026-12-03 Claude: B-01 완료 — QMS PLM 어댑터를 PLM 실제 계약(parts·revisions·search·site_id)으로 전환, Mock PLM 교체, reference E2E 5/5.
- 2026-12-03 Claude: B-03 완료 — 실 AX-PLM(OIDC·임시 SQLite)+QMS 4072 관통 7/7(`tests/b03-e2e.mjs`, 시험용 IdP). F-01 PLM 검색 project 범위 불일치 발견 → REQ-QP-001 R9 요청, QMS는 검색 후보에서 project part 제외(`2a2b372`).
- 2026-12-04 Codex: PLM source commit `f0c3e5f` push 성공. PLM-02 대형 스냅샷 push는 GitHub HTTP 403으로 거부; PLM-02~07은 `mkharry`에 로컬 커밋 보존. 우회하지 않으며 AX-EP submodule 포인터 갱신은 Main 조율 대상.
