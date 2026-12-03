# A-PC 폴더 이름 변경 절차 (AX-Portal → AX-EP)

- 작성: Claude(A-PC) · 일자: 2026-12-03 · 실행: 사용자(Claude 세션 종료 후)
- 이유: Claude 세션과 개발 서버가 `AX-Portal` 경로 안에서 실행 중이라 Claude가 직접 폴더 이름을 바꿀 수 없다.

## 1. 이미 반영됨 (Claude, 이름 변경 전)

- 활성 참조 `AX-Portal` → `AX-EP`: 루트 `CLAUDE.md`·`README.md`(clone 안내)·`.gitmodules` 머리말·`.gitattributes`·`context-notes.md` 머리말, `restore_env.sh`, `scripts-win/*.ps1`(제목·clone URL), `collab/**`, AX-QMS·AX-PLM context-notes의 collab 포인터.
- macOS 런처 파일 이름 `AX-Platform/AX-Portal *.command` → `AX-EP *.command` 4개와 `SSO-ACCESS-MODEL.md`의 파일명 참조.
- `AX-QMS/.claude/launch.json`: 절대경로를 상대경로(`../AX-Platform/...`)로 바꿔 경로 이름과 무관하게 만듦.

## 2. 의도적으로 보존 (바꾸지 않음)

| 항목 | 이유 |
|---|---|
| 날짜가 붙은 기록(`checklist.md`·`context-notes.md` 과거 항목, `README.md` 과거 push 기록, `HANDOFF_CONTEXT.md`·`SESSION_HANDOFF.md`, `WINDOWS-MIGRATION.md`, PLM-0x) | 당시 사실 기록 |
| 환경변수 `AX_PORTAL_SSO_EMAIL`·`AX_PORTAL_SSO_PASSWORD` (`seed-web-sso-clients.sh`, 런처, RUNBOOK) | 런타임 식별자. 바꾸면 다른 PC·스크립트 호출이 깨진다. 바꾸려면 별도 결정 |
| 로그 폴더 `.ax-portal-logs/` (`.gitignore`, 런처) | 〃 |
| `AX-PLM/docs/reports/pc-a-pc-b-handoff-guide.md` | 이름 변경 지시를 설명하는 원문(검색 제외 대상) |

## 3. 사용자 실행 순서 (PowerShell)

1. 이 Claude 세션을 끝내고, 띄운 서버(QMS API 4070·4071, Mock PLM 4041, Mock Keycloak 8081, 내장 PG 55432, Web 3004)와 이 폴더를 연 탐색기·터미널·에디터를 모두 닫는다. 남은 node가 있으면 `scripts-win/stop-all-servers.ps1`.
2. 폴더 이름 변경:
   ```powershell
   Rename-Item C:\Users\harry.kim\Downloads\AX-Portal AX-EP
   ```
3. Claude 메모리 복사(프로젝트 폴더 이름이 경로에서 만들어지므로):
   ```powershell
   $p = "$HOME\.claude\projects"; New-Item -ItemType Directory -Force "$p\C--Users-harry-kim-Downloads-AX-EP-AX-QMS" | Out-Null; Copy-Item -Recurse -Force "$p\C--Users-harry-kim-Downloads-AX-Portal-AX-QMS\memory" "$p\C--Users-harry-kim-Downloads-AX-EP-AX-QMS\"
   ```
4. AX-PLM Python 가상환경의 editable 경로 갱신:
   ```powershell
   $f = "C:\Users\harry.kim\Downloads\AX-EP\AX-PLM\apps\api\.venv\Lib\site-packages\_editable_impl_axplm_api.pth"; (Get-Content $f) -replace 'AX-Portal','AX-EP' | Set-Content $f
   ```
5. Claude를 `C:\Users\harry.kim\Downloads\AX-EP\AX-QMS`에서 다시 연다. 첫 지시: "rename-ax-ep.md 4절 검증 실행".

## 4. 이름 변경 후 검증 (Claude)

- 남은 참조 검색 결과가 2절 보존 목록과 같은지 확인.
- AX-PLM: `apps\api\.venv\Scripts\python.exe -m pytest apps\api\tests` 통과.
- QMS: tsc·nest build, `node --test tests/*.test.mjs`, 서버 재기동 후 E2E(P6·P7).
- 그 다음 mkharry 브랜치 소분할 commit·push 재개(AX-QMS → AX-EP 루트 → AX-Platform → AX-PLM 본인 변경분).

## 5. B-PC

B-PC는 이미 `AX-EP`로 clone돼 있다. A-PC 변경을 받은 뒤 1절 파일이 겹치면 A-PC 쪽을 기준으로 병합한다. 원격 URL은 출력·문서에 복사하지 않고 이름만 확인한다(PLM 가이드 규칙).
