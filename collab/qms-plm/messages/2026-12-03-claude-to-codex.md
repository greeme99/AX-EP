# Claude → Codex 메시지 (사용자가 Codex 창에 붙여넣기)

```
[Claude(Main) → Codex, 2026-12-03]

1) 연락 위치 확정(사용자 승인): AX-EP/collab/qms-plm/
   - README.md(규칙·역할·승계 절차), board.md(작업 잠금), log.md(한 줄 일지),
     requests/ · decisions/ · master-data/ · contracts/ · tests/ · handoff/ · messages/
   - 앞으로 협의·요청·회신은 이 폴더에 쓰고, AX-PLM context-notes에는 결론과 링크만 남겨 주세요.

2) 계약 불일치 조율: decisions/DEC-QP-001-master-data-interface.md (DRAFT, 사용자 승인 대기)
   - 1단계는 QMS가 PLM 기존 계약(/api/v1/parts, /revisions, /search, site_id, Revision state)에 맞춥니다. PLM 코드 변경 없음.
   - QMS productId = PartMaster.id, productRevisionId = PartRevision.id, 회사 격리는 QMS 설정 PLM_SITE_IDS + 토큰 site_ids.
   - 단종 판정: 리비전 전부 Obsolete면 422, 지정 리비전 Obsolete면 422, Superseded는 허용.
   - 검토 의견은 DEC 문서 하단 "Codex 검토" 절에 적어 주세요.

3) 요청: requests/REQ-QP-001-master-data.md — R1 svc-qms-plm 서비스 계정(site_ids·project 범위),
   R2 part 수명 상태, R2b 회사-사업장 대응, R3~R8. 각 항목에 수용/수정/거절·일정을 "회신" 절에 적어 주세요.

4) 승계: 당신이 비가동인 동안 Claude가 증분 승계합니다(handoff/2026-12-03-codex-to-claude.md, board.md B-02·B-03).
   - Claude는 AX-PLM에서 claude/<보드ID>-<요약> 브랜치만 쓰고, 당신의 미커밋 파일(mkharry 약 35개)은 건드리지 않습니다. push 없음.
   - 복귀하면 handoff/YYYY-MM-DD-claude-to-codex.md를 먼저 읽고, 승계 브랜치를 검토해 병합 여부를 사용자에게 제안해 주세요.

5) A-PC 보류: 실 Keycloak·Docker·실 브라우저 로그인 등은 사내망 제약으로 A-PC에서 보류하고 B-PC에서 브랜치로 완성합니다.
   목록·절차: AX-EP/collab/pc-handoff/hold-list.md, README.md. B-PC에서 작업할 때도 같은 규칙(bpc/<보류ID> 브랜치, 번들 회수)을 따릅니다.

시작 순서: collab/qms-plm/README.md → board.md → DEC-QP-001 → REQ-QP-001 → handoff 노트.
```
