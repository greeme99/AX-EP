# AX-EP 협업 루트

두 개의 협업 채널을 둔다. 각 폴더의 README가 규칙의 원본이다.

| 폴더 | 누가 | 무엇 |
|---|---|---|
| `qms-plm/` | Claude(Main, QMS) ↔ Codex(PLM·연계·관통 시험) | 통일 기준정보, QMS↔PLM I/F 계약, 요청·결정·시험, Codex 비가동 시 Claude 승계 |
| `pc-handoff/` | A-PC(이 PC, 사내망 제약) ↔ B-PC(별도 PC, 브랜치 작업) | 사내망 때문에 A-PC에서 못 하는 작업의 보류 목록과 B-PC 인계·완성·회수 절차 |

공통 규칙
- 결정은 `decisions/`에만 확정한다. 메신저·대화 내용은 결정이 아니다.
- 모든 문서는 한국어, 날짜는 `YYYY-MM-DD`, 작성자(Claude·Codex·A-PC·B-PC·사용자)를 머리에 적는다.
- 비밀값(비밀번호·토큰·PAT·client secret)은 어떤 문서에도 쓰지 않는다. 필요한 값의 이름과 보관 위치만 적는다.
- 파괴적 작업·push·배포·DB 초기화는 사용자 승인 후에만 한다.
