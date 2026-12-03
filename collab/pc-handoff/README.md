# A-PC ↔ B-PC 협업 가이드 (보류 항목 인계·완성·회수)

- 작성: Claude(A-PC) · 일자: 2026-12-03 · 승인: 사용자 2026-12-03
- A-PC: 이 PC(사내망, 인터넷·설치 제약). 주 개발 PC. 증분 개발은 계속하되 `hold-list.md` 항목은 하지 않는다.
- B-PC: 별도 PC(인터넷·Docker·설치 가능). 브랜치를 나눠 보류 항목만 완성한다.

## 1. 저장소 현황과 기준선

| 대상 | 경로(A-PC) | git | 비고 |
|---|---|---|---|
| AX-PLM | `AX-EP/AX-PLM` | 있음, 브랜치 `mkharry`, 원격 `origin` | 미커밋 변경 약 35개(소유자 확인 필요, 보드 B-05) |
| QMS API·Web | `AX-EP/AX-Platform/platform` (apps/qms, apps/qms-web) | **없음** | 브랜치 작업 전에 기준선 필요 |
| QMS 문서 | `AX-EP/AX-QMS` | **없음** | 〃 |
| 협업 문서 | `AX-EP/collab` | **없음** | 〃 |

기준선 제안(사용자 승인 필요, 아직 실행하지 않음): A-PC에서 `AX-Platform/platform`, `AX-QMS`, `collab`에 각각 `git init` 후 `main`에 기준선 커밋(`.gitignore`에 `node_modules`·`dist`·`.next`·`.env*`·임시 DB 포함). 원격 push는 하지 않는다(U-01).

## 2. 전달 방식 (push 없이)

사내망·push 금지 때문에 **git bundle 파일**로 주고받는다. 사내 승인 매체(공유 드라이브·USB 등)를 쓴다.

```powershell
# A-PC → B-PC: 기준선 전달
git -C <repo> bundle create <repo>-main-2026-12-03.bundle main
# B-PC: 받기
git clone <repo>-main-2026-12-03.bundle <repo>
```
```powershell
# B-PC → A-PC: 작업 브랜치 회수
git -C <repo> bundle create <repo>-bpc-H-01.bundle main..bpc/H-01-real-keycloak
# A-PC: 검토용으로 가져오기(병합 전 확인)
git -C <repo> fetch <repo>-bpc-H-01.bundle bpc/H-01-real-keycloak:bpc/H-01-real-keycloak
```
번들에는 `.env`·비밀값·DB 덤프를 넣지 않는다. 비밀값은 각 PC에서 따로 만든다.

## 3. 브랜치 규칙

- B-PC 작업 브랜치: `bpc/<보류ID>-<요약>` (예: `bpc/H-01-real-keycloak`, `bpc/H-02-compose`). 보류 항목 하나에 브랜치 하나.
- A-PC 증분 개발: `main`(또는 사용자가 정한 개발 브랜치). Claude 승계 PLM 작업은 `claude/<보드ID>-<요약>`(qms-plm README 5절).
- B-PC는 A-PC 소유 기능 코드를 고치지 않는다. 보류 항목에 필요한 것(시드 스크립트, compose, 설정 예시, 실 환경 시험 결과, 실 환경에서 드러난 버그의 최소 수정)만 바꾼다. 기능 버그는 고치지 말고 `bpc-report`에 적어 A-PC가 고치게 한다.
- 충돌 방지: B-PC 착수 시 `hold-list.md` 상태를 CLAIMED로 바꾼 커밋을 첫 커밋으로 한다. A-PC는 CLAIMED 항목 관련 파일(시드·deploy·compose)을 그동안 만지지 않는다.

## 4. B-PC 작업 절차 (항목마다)

1. 최신 A-PC 번들로 `main` 갱신 → `bpc/<ID>-…` 브랜치 생성 → `hold-list.md` 상태 CLAIMED 커밋.
2. `hold-list.md`의 "B-PC 완료 조건"을 그대로 수행한다. 명령은 각 프로젝트 문서를 따른다.
   - QMS: `AX-QMS/CLAUDE.md` 검증 명령, `apps/qms/tests/e2e/README.md`(실 Keycloak이면 `MOCK_IDP` 대신 실 토큰 발급 방식 기록).
   - PLM: `AX-PLM/AGENTS.md`, `AX-PLM/docs/07-test-plan.md`.
3. 결과를 `collab/pc-handoff/reports/<ID>-<YYYY-MM-DD>.md`로 남긴다: 환경(OS·버전), 실행 명령, PASS/FAIL 수, 바꾼 파일, 남은 문제, A-PC가 할 일.
4. 상태를 DONE(B-PC)으로 바꾸고 번들로 회수 전달한다.

## 5. A-PC 회수 절차

1. 번들을 `fetch`해 브랜치로 받는다(바로 병합하지 않음).
2. Claude가 diff를 검토한다: 범위(보류 항목 파일만인지), 비밀값 포함 여부, 기능 코드 변경 여부.
3. A-PC에서 재현 가능한 부분(타입체크·빌드·Mock 기반 E2E)을 다시 돌린다.
4. 사용자 승인 후 `main`에 병합, `hold-list.md` 상태 DONE, 관련 `checklist.md`·`context-notes.md` 갱신.

## 6. B-PC 시작 시 붙여넣을 지시 (Claude 또는 Codex 창)

```
너는 B-PC 작업자다. AX-EP/collab/pc-handoff/README.md와 hold-list.md를 먼저 읽어라.
이번 작업: <보류ID> (예: H-01 실 Keycloak).
규칙: 브랜치 bpc/<보류ID>-<요약>에서만 작업, 첫 커밋은 hold-list 상태 CLAIMED, 보류 항목 범위 밖 기능 코드 수정 금지(발견한 버그는 보고서에 기록),
비밀값을 파일·커밋·보고서에 쓰지 말 것, push 금지(번들로 회수), 끝나면 collab/pc-handoff/reports/<보류ID>-<날짜>.md 작성 후 상태 DONE(B-PC).
```
