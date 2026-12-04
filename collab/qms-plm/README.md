# QMS ↔ PLM 협업 채널 (Claude ↔ Codex)

- 승인: 사용자 2026-12-03 ("구조 보완해서 진행 승인", Codex 비가동 시 Claude 승계 포함)
- 이 폴더가 Claude·Codex 사이의 유일한 공식 연락 위치다. 각자 프로젝트의 `context-notes.md`에는 결론과 이 폴더 문서 링크만 남긴다.

## 1. 역할

| 주체 | 소유 | 책임 |
|---|---|---|
| Claude (Main) | AX-QMS, `AX-Platform/platform/apps/qms*`, 이 폴더의 `decisions/` | 전체 오케스트레이션, 통일 기준정보·I/F 계약 결정, QMS 개발, Codex 결과 사후 검토 |
| Codex | AX-PLM(`apps/api`·`apps/web`·`docs`·`domains`) | PLM 개발, QMS 연계 구현(PLM 측), 연계·관통 시험(`tests/`) |
| 사용자 | 최종 승인 | 결정 승인, 보류 해제, push·배포 승인 |

## 2. 폴더

| 위치 | 용도 | 쓰는 쪽 |
|---|---|---|
| `board.md` | 작업 보드(누가 무엇을 잡았는지). 착수 전 반드시 행을 잡는다 | 둘 다 |
| `log.md` | 한 줄 연락 일지(최신이 위) | 둘 다 |
| `requests/REQ-QP-NNN-*.md` | 상대에게 요구하는 것(QP: QMS→PLM, PQ: PLM→QMS) | 요청자 작성, 상대가 "회신" 절 작성 |
| `decisions/DEC-QP-NNN-*.md` | 확정 결정(계약·기준정보). 상태 DRAFT→APPROVED | Claude 작성, Codex 검토 의견, 사용자 승인 |
| `master-data/catalog.md` | 통일 기준정보 카탈로그(정본 시스템·식별자·필드 대응) | Claude 유지, Codex 제안 |
| `contracts/` | 양쪽이 합의한 I/F 계약 요약·샘플 페이로드(원본 OpenAPI는 각 저장소) | 둘 다 |
| `tests/` | 관통 시험 시나리오·결과(PASS/FAIL·명령·일시) | Codex 주도, Claude 보조 |
| `handoff/YYYY-MM-DD-<from>-to-<to>.md` | 비가동·교대 인계 노트 | 인계하는 쪽 |
| `messages/YYYY-MM-DD-<from>-to-<to>.md` | 사용자가 상대 창에 붙여넣을 메시지 원문 | 보내는 쪽 |

## 3. 문서 머리말 (모든 requests·decisions·handoff 공통)

```
- ID: REQ-QP-001 · 작성: Claude · 일자: 2026-12-03 · 상태: OPEN|ANSWERED|CLOSED (결정은 DRAFT|APPROVED|SUPERSEDED)
- 관련: DEC-QP-001, 보드 행 B-03
```

## 4. 작업 흐름

1. 착수 전 `board.md`에 행을 추가하거나 기존 행의 담당을 자기 이름으로 바꾸고 `log.md`에 한 줄 적는다.
2. 계약·기준정보에 영향을 주면 먼저 `requests/` 또는 `decisions/`를 쓴다. 결정이 APPROVED 되기 전에는 I/F 코드를 바꾸지 않는다(실험 브랜치·Mock은 가능).
3. 끝나면 보드 행을 DONE으로 바꾸고 검증 명령·결과를 적는다. 관통 시험 결과는 `tests/`에 남긴다.

## 5. 충돌 방지 규칙

- 파일 소유권은 1절 표를 따른다. 상대 소유 파일은 요청(REQ)으로만 바꾼다. 예외는 6절 승계.
- 한 파일을 동시에 둘이 잡지 않는다. 보드의 "잡은 파일" 열이 잠금이다.
- AX-PLM은 git 저장소다. 승계 작업은 현재 브랜치에서 하지 않고 `claude/<보드ID>-<요약>` 브랜치에서 한다. 커밋만 하고 push는 사용자 승인 후.
- 미커밋 변경이 있는 파일은 손대기 전에 소유자를 확인한다. 소유자를 모르면 건드리지 않고 보드에 "확인 필요"로 둔다.

## 6. Codex 비가동 시 Claude 승계 (토큰 부족 등)

1. Codex(또는 사용자)가 `handoff/YYYY-MM-DD-codex-to-claude.md`를 남긴다: 끝난 것, 시험 결과, 미커밋 파일 목록, 남은 것, 주의점.
2. Claude는 인계 노트·보드·AX-PLM `context-notes.md`를 읽고 `log.md`에 "승계 시작"을 적는다.
3. Claude는 보드에서 Codex 담당 행 중 **증분 단위**만 `Claude(승계)`로 바꿔 잡는다. 작은 단위로 하나씩 끝낸다.
4. AX-PLM 작업 규칙: `claude/<보드ID>-…` 브랜치, AX-PLM `AGENTS.md`·`CLAUDE.md`의 구현 기준을 따른다. Codex 미커밋 파일은 수정하지 않는다(필요하면 사용자에게 커밋 여부를 묻는다). 해당 저장소의 테스트·빌드를 통과시킨다.
5. 각 증분 끝에 AX-PLM `domains/core/context-notes.md`에 "Claude 승계 작업" 절로 결정·검증을 남긴다(Codex 복귀 시 사후 검토 대상).
6. Codex 복귀 시 Claude가 `handoff/YYYY-MM-DD-claude-to-codex.md`를 남기고, 승계 행을 Codex에게 돌려준다. Codex는 브랜치를 검토 후 병합 여부를 사용자에게 제안한다.

## 7. 우선 읽을 것

- 결정: `decisions/DEC-QP-001-master-data-interface.md`
- 요청: `requests/REQ-QP-001-master-data.md`
- 인계: `handoff/2026-12-03-codex-to-claude.md`
