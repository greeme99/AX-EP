# 인계: Codex → Claude (Codex 토큰 부족 비가동)

- 작성: Claude(사용자가 전달한 Codex 메모를 옮겨 적음) · 일자: 2026-12-03 · 상태: Claude 승계 중
- 원문 기록: AX-PLM `domains/core/context-notes.md` "2026-12-03 PLM–QMS 기준정보 협의 요청"

## Codex 보고
- 추가 파일: `AX-PLM/apps/api/tests/test_auth.py`, `AX-PLM/apps/web/src/auth.test.ts`, 게이트·협의 기록.
- 기존 미커밋 PLM 소스 변경(약 35개 파일, 브랜치 `mkharry`)은 Codex가 건드리지 않았다. 소유자 확인 전 Claude도 수정하지 않는다.
- API 30개·Web 7개 시험과 Web 빌드 통과. OIDC 시험은 모의 키·토큰 기반이며 실 Keycloak·Chrome 로그인 검증은 남음.
- Docker 검증 보류.
- QMS 참조 클라이언트(`/products`·`companyCode`)와 PLM 계약(`/parts`·`site_id`·`project_id`) 불일치 → Claude 조율 후 PLM 증분.

## Claude 처리
- 불일치 조율: `decisions/DEC-QP-001-master-data-interface.md`(DRAFT). 1단계는 QMS가 PLM 계약에 맞추므로 PLM 코드 변경 없음.
- 승계 범위: 보드 B-02·B-03(실 Keycloak·Docker가 필요한 부분은 A-PC 보류 → `../pc-handoff/hold-list.md`).
- 확인 필요(사용자): AX-PLM 미커밋 35개 파일의 소유자와 커밋 여부. 확인 전에는 승계 작업을 `claude/…` 브랜치에서 새 파일 위주로만 한다.
