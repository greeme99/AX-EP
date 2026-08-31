# AX-Portal — macOS → Windows 이행 기록

> 작성일: 2026-08-31 | 대상 PC: `laptop-mk` (Windows x64)
> 이전 환경: macOS (Apple Silicon, `/Users/greeme/Claude/workspace`)
> 현재 경로: `C:\Users\0208m\Downloads\Workspace\AX-Portal`

---

## Summary

폴더 복사만으로는 이행이 완료되지 않는다. **Git 메타데이터·플랫폼 종속 바이너리·경로 하드코딩** 3가지가 모두 macOS 상태로 남아 있었다.
본 문서는 발견된 이슈와 조치, 그리고 남은 수동 작업을 기록한다.

---

## 1. 발견된 이슈 (진단 결과)

| # | 구분 | 증상 | 근본 원인 | 심각도 |
|---|---|---|---|---|
| 1 | Git | `git status` 에 약 200개 파일이 전부 `M`(수정됨)으로 표시 | `.git/config` 의 `core.filemode=true` 가 macOS에서 그대로 복사됨. Windows는 실행 비트(755)를 보존하지 못해 전부 `100755 → 100644` 모드 변경으로 인식 | **높음** |
| 2 | Git | `LF will be replaced by CRLF` 경고 다발 | 시스템 전역 `core.autocrlf=true` (Git for Windows 기본값) + `.gitattributes` 부재 | **높음** |
| 3 | Node | 전 모듈 실행 불가 | `node_modules` 가 **darwin-arm64** 네이티브 바이너리로 채워짐<br>`@tailwindcss/oxide-darwin-arm64`, `lightningcss-darwin-arm64`, `@esbuild/darwin-arm64`, `@img/sharp-darwin-arm64`, `libquery_engine-darwin-arm64.dylib.node` | **치명적** |
| 4 | Python | `.venv` 실행 불가 | `pyvenv.cfg` 가 `/Users/greeme/.pyenv/versions/3.12.3` 을 가리킴. `bin/` 구조(Windows는 `Scripts/`) | **치명적** |
| 5 | 스크립트 | `start-all-servers.sh` 동작 불가 | `WS="/Users/greeme/Claude/workspace"` 하드코딩, `lsof`, `nohup &`, `open -a "Google Chrome"`, `source .venv/bin/activate` 전부 macOS 전용 | **높음** |
| 6 | 파일시스템 | `__MACOSX/` 삭제 불가 | Windows 260자 경로 제한(MAX_PATH). `LongPathsEnabled=0` | 중간 |
| 7 | 파일시스템 | `.DS_Store` 340여 개 잔존 | macOS 압축/복사 잔재 | 낮음 |
| 8 | Git | 12개 모듈이 **고아 서브모듈** | 부모 저장소는 gitlink(160000)로 기록하나 `.gitmodules` 파일이 없음 → 신규 clone 시 빈 폴더가 됨 | **높음** |
| 9 | Git | 7개 모듈이 원격 저장소 없음 | AX-CRM, AX-PLM, AX-PP_MRP, AX-Platform, AX-QMS, AX-WMS, Project_document → **이 PC에만 존재** | **높음** |
| 10 | Git | `AX-R&D` 의 origin 이 `AX-ERP.git` 을 가리킴 | 원격 설정 오류 | 중간 |

---

## 2. 조치 내역 (완료)

### 2-1. Git 저장소 설정 교정

```bash
git config core.filemode false          # 실행비트 오탐 제거 (핵심)
git config --unset core.precomposeunicode   # macOS 전용 NFD 정규화 설정 제거
git config core.autocrlf false          # .gitattributes 로 개행을 통제하므로 비활성
git config core.longpaths true          # 260자 초과 경로 지원
git config core.quotepath false         # 한글 파일명 정상 표시
git config --global --add safe.directory C:/Users/0208m/Downloads/Workspace/AX-Portal
```

**효과**: `git status` 변경 파일 약 200건 → 실제 변경분만 표시.

### 2-2. `.gitattributes` 신규 생성

저장소에는 항상 LF, 작업 트리에서만 플랫폼별 개행을 허용하는 정책.

- `*.sh`, `Dockerfile`, `*.yml`, `.env*` → **LF 고정** (Docker/Linux 실행 보장)
- `*.ps1`, `*.bat`, `*.cmd` → **CRLF 고정** (Windows 네이티브 실행 보장)
- 바이너리(`*.dylib`, `*.node`, `*.pptx` 등) → 변환 금지

> macOS PC로 다시 돌아가더라도 이 파일 덕분에 개행 충돌이 재발하지 않는다.

### 2-3. `.gitignore` 보강

`.venv/`, `__pycache__/`, `.turbo/` 등 플랫폼 종속 산출물과
macOS 잔재(`.DS_Store`, `__MACOSX/`, `._*`) + Windows 잔재(`Thumbs.db`, `Desktop.ini`) 동시 차단.

### 2-4. macOS 산출물 제거

`.DS_Store` **340여 개** 삭제, `__MACOSX/` 삭제(robocopy 기법으로 MAX_PATH 우회),
`node_modules`/`.venv`/`.next`/`__pycache__` **55개 트리** 삭제 — 실패 0건.

### 2-5. Node 런타임 재구성

전 워크스페이스를 Windows 네이티브 바이너리로 재설치.

| 워크스페이스 | 패키지 매니저 | 결과 |
|---|---|---|
| AX-Platform/platform (17 projects) | pnpm 9.0.0 | 정상 |
| AX-SCM (3 projects) | pnpm 11.7.0 | 정상 |
| AX-R&D (4 projects) | pnpm 11.7.0 | 정상 (1회 재시도) |
| AX-MES/mes-portal | npm | 정상 |
| AX-MES/api | npm | 정상 |
| AX-PP_MRP | npm | 정상 |
| AX-ERP/prototype/frontend | npm | 정상 |

**교체 확인된 네이티브 바이너리**

| 이전 (macOS) | 이후 (Windows) |
|---|---|
| `@tailwindcss/oxide-darwin-arm64` | `@tailwindcss/oxide-win32-x64-msvc` |
| `lightningcss-darwin-arm64` | `lightningcss-win32-x64-msvc` |
| `libquery_engine-darwin-arm64.dylib.node` | `query_engine-windows.dll.node` |
| `@img/sharp-darwin-arm64` | `@img/sharp-win32-x64` |

### 2-6. 이행 중 발견·수정한 부수 이슈

| 이슈 | 조치 |
|---|---|
| Corepack 이 `packageManager` 핀 다운로드 시 대화형 확인을 띄워 비대화형 설치 실패 | `COREPACK_ENABLE_DOWNLOAD_PROMPT=0` 환경변수 설정 (`setup-windows.ps1` 내장) |
| `pnpm-workspace.yaml` 의 `allowBuilds` 값이 `"set this to true or false"` **플레이스홀더**로 방치 → pnpm 11 이 sharp·esbuild·prisma 빌드 스크립트를 전부 무시 | AX-SCM / AX-Platform 의 `allowBuilds` 를 실제 boolean 으로 확정 (`.bak` 백업 보관) |
| `npx prisma generate` 가 전역 prisma 8.x-rc 를 끌어와 `CLI.UNKNOWN_COMMAND` | 워크스페이스 로컬 바이너리(`pnpm exec` / `npm exec`)로 변경 |
| pnpm 심볼릭 링크 생성 중 `ERR_PNPM_EBUSY` | 재시도로 해소. 반복 시 실시간 검사 예외 등록 또는 `--node-linker=hoisted` 권장 |

### 2-7. Windows 전용 스크립트 신규 작성 (`scripts-win/`)

| 스크립트 | 용도 |
|---|---|
| `purge-mac-artifacts.ps1` | macOS 산출물 일괄 제거 (`-WhatIf` 미리보기 지원) |
| `setup-windows.ps1` | 툴체인 점검 → Node 의존성 설치 → Prisma 재생성 → Python venv 재생성 |
| `start-all-servers.ps1` | 전체 서버 기동 (`-Only MES,PLM`, `-NoBrowser` 옵션) |
| `stop-all-servers.ps1` | 지정 포트 점유 프로세스만 선별 종료 |
| `verify-windows.ps1` | 이행 검증 (darwin 잔재·네이티브 바이너리·Git 설정) |

> 기존 `.sh` 스크립트는 **삭제하지 않았다**. macOS PC로 복귀하거나 WSL/Docker 에서 계속 사용할 수 있다.

---

## 3. 검증 결과 (2026-08-31)

| 항목 | 결과 |
|---|---|
| darwin 네이티브 잔재 | 없음 (harness_backup 의 macOS 백업은 의도된 것으로 제외) |
| `.DS_Store` / `__MACOSX` | 없음 |
| Windows 네이티브 바이너리 | 정상 (oxide / lightningcss / prisma engine) |
| Node 워크스페이스 7종 | 전부 설치 완료 |
| Python venv 2종 | 전부 재생성 완료 (cp312-win_amd64 휠) |
| Git 설정 | filemode=false, autocrlf=false, longpaths=true, .gitattributes 존재 |
| **서버 기동** | **10/10 포트 LISTEN 확인** |

기동 확인: MES 3000, PLM 3001, WMS 3002, CRM 3003, QMS 3004, PP/MRP 3006, R&D 3007, SCM 3009, EIS 3010, ERP 8000

> 최초 실행에서 R&D(3007)만 실패했다. 원인은 `pnpm run dev -- -p 3007` 의 `--` 구분자 —
> pnpm 은 npm 과 달리 `--` 가 필요 없고, 붙이면 Next.js 가 뒤 인자를 프로젝트 디렉터리로 오인한다. 제거 후 정상.

---

## 4. 남은 수동 작업 (사용자 확인 필요)

### 4-1. [권장] Windows 긴 경로 지원 활성화

pnpm 은 `node_modules/.pnpm/<pkg>@<ver>/node_modules/...` 구조라 260자를 쉽게 넘는다.
현재 `LongPathsEnabled=0`. 이번 설치는 통과했으나 의존성이 늘면 실패할 수 있다.

**관리자 PowerShell** 에서 실행 후 재부팅:

```powershell
New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force
```

### 4-2. [중요] 고아 서브모듈 및 원격 저장소 정비

12개 모듈이 gitlink 로 기록되어 있으나 `.gitmodules` 가 없다.
이 PC 에서는 폴더가 있어 개발에 지장이 없지만, **신규 clone 시 빈 폴더가 된다.**

| 모듈 | origin |
|---|---|
| AX-EIS | `github.com/greeme99/AX-EIS.git` |
| AX-ERP | `github.com/greeme99/AX-ERP.git` |
| AX-MES | `github.com/greeme99/AX-MES.git` |
| AX-SCM | `github.com/greeme99/AX-SCM.git` |
| **AX-R&D** | `github.com/greeme99/AX-ERP.git` ← **잘못된 원격** |
| AX-CRM / AX-PLM / AX-PP_MRP / AX-Platform / AX-QMS / AX-WMS / Project_document | **원격 없음 — 이 PC 에만 존재** |

**조치 필요**
1. `AX-R&D` 의 origin 교정
2. 원격 없는 7개 모듈의 GitHub 저장소 생성 후 push (**현재 백업본 없음 — 디스크 장애 시 유실**)
3. 확정 후 `.gitmodules` 생성 및 커밋

### 4-3. [선택] 실시간 검사 예외 등록

`ERR_PNPM_EBUSY` 재발 시 Windows 보안 실시간 검사에서
`C:\Users\0208m\Downloads\Workspace\AX-Portal` 을 예외 등록하면 설치 속도도 개선된다.

### 4-4. [참고] 리소스

10개 동시 기동은 노트북 부하가 크다. 필요한 모듈만 선택 기동을 권장한다.

---

## 5. 이제부터의 작업 절차 (Windows)

```powershell
# 서버 기동 / 상태확인 / 중지
powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1
powershell -ExecutionPolicy Bypass -File scripts-win\healthcheck.ps1
powershell -ExecutionPolicy Bypass -File scripts-win\stop-all-servers.ps1

# 일부만 기동
powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1 -Only MES,PLM -NoBrowser

# 환경이 깨졌을 때: 초기화 후 재구성
powershell -ExecutionPolicy Bypass -File scripts-win\purge-mac-artifacts.ps1 -WhatIf
powershell -ExecutionPolicy Bypass -File scripts-win\purge-mac-artifacts.ps1
powershell -ExecutionPolicy Bypass -File scripts-win\setup-windows.ps1
powershell -ExecutionPolicy Bypass -File scripts-win\verify-windows.ps1
```

> PowerShell 콘솔에 한글이 깨져 보이면 `chcp 65001` 실행 후 재시도한다.
> 스크립트 파일은 UTF-8 BOM 으로 저장되어 있어 내용 자체는 정상이다.

---

## 6. Git 저장소 정비 (2026-08-31, 2차 작업)

### 6-1. 서브모듈 원격 저장소 확정

12개 모듈 전부를 **Private** 저장소로 확정하고 `.gitmodules` 를 신규 작성했다.

| 모듈 | 원격 저장소 | 이번 작업 |
|---|---|---|
| AX-CRM | `greeme99/AX-CRM` | 신규 생성 + push |
| AX-PLM | `greeme99/AX-PLM` | 신규 생성 + push (아래 6-3 참고) |
| AX-PP_MRP | `greeme99/AX-PP_MRP` | 신규 생성 + push |
| AX-Platform | `greeme99/AX-Platform` | 신규 생성 + push |
| AX-QMS | `greeme99/AX-QMS` | 신규 생성 + push |
| AX-WMS | `greeme99/AX-WMS` | 신규 생성 + push |
| Project_document | `greeme99/Project_document` | 신규 생성 + push |
| AX-R&D | `greeme99/AX-RnD` | **origin 교정** + 신규 생성 + push |
| AX-EIS | `greeme99/AX-EIS` | 기존 저장소에 push |
| AX-ERP | `greeme99/AX-ERP` | 기존 저장소에 push |
| AX-SCM | `greeme99/AX-SCM` | 기존 저장소에 push |
| AX-MES | `greeme99/AX-MES` | **보류 — 6-4 참고** |

> 폴더명 `AX-R&D` 의 `&` 는 GitHub 저장소명에 쓸 수 없어 원격명은 `AX-RnD` 로 매핑했다.
> `AX-R&D` 의 origin 이 `AX-ERP.git` 을 가리키고 있었다 — 그대로 push 했다면 R&D 코드가 ERP 저장소를 오염시킬 뻔했다.

### 6-2. 미커밋 작업 커밋

macOS 에서 작업 후 커밋되지 않은 변경분을 모듈별로 커밋했다 (AX-SCM 66, AX-Platform 41, AX-MES 54, AX-R&D 40, AX-EIS 29, AX-ERP 3782, AX-PP_MRP 3, AX-CRM 6, Project_document 1 파일).

**AX-ERP 의 3,782건 중 3,694건은 macOS `.venv` 삭제분이다.** AX-ERP 의 `.gitignore` 에
`.DS_Store` 한 줄만 있어 가상환경 전체가 저장소에 커밋되어 있었다. `.gitignore` 를 보강해
플랫폼 종속 산출물의 추적을 끊었다 (신규 파일 3,286건 → 33건).

> `prototype/app/erp.db` 는 이미 추적 중이라 `.gitignore` 규칙의 영향을 받지 않는다.
> 추적을 끊으려면 `git rm --cached prototype/app/erp.db` 를 별도로 실행해야 한다.

### 6-3. 구 AX-PLM 저장소 처리

`greeme99/AX-PLM` 이 이미 존재했고 다음 문제가 있었다.

- **Public** 상태로 GitHub Pages(`greeme99.github.io/AX-PLM`) 공개 배포 중 — 내부 개발문서·참조문서·과제리스트(xlsx)가 노출
- 내용물이 PLM 이 아니라 **R&D 포털 스캐폴드** (저장소명 오배정)
- 로컬 AX-PLM(22커밋)과 **공통 조상이 전혀 없음**

조치: Pages 비활성화 → Private 전환 → `AX-RnD-legacy-scaffold` 로 개명(이력 보존) →
새 `AX-PLM`(Private) 생성 후 로컬 이력 push. **강제 푸시는 하지 않았다.**

### 6-4. AX-MES 병합 (완료)

AX-MES 는 원격에 로컬에 없는 커밋 3건이 있어 분기 상태였다. 분석 결과:

| 충돌 | 건수 | 실체 | 채택 |
|---|---|---|---|
| `.claude/**`, `CLAUDE.local.md.example` | 15 | **내용 차이 0줄 — 실행비트(filemode)만 상이** | 원격 |
| `mes-portal/src/lib/auth.ts` | 1 | import 경로 **1줄만** 상이 (로직 78줄은 양쪽 동일) | 원격 |
| `mes-portal/package.json` | 1 | `@ax/auth`·`@ax/design-system` 의존성 2줄 | 원격 |
| `mes-portal/tailwind.config.ts` | 1 | design-system preset 폴백 로직 | 원격 |

**로컬 고유 작업은 없었다.** SSO 가드(127줄), PLM 연동 모듈(107줄), 대시보드(256줄),
DB 마이그레이션 등 macOS 작업분은 이미 원격에 동일하게 push 되어 있었다.
`git diff main origin/main` 기준 차이는 26개 파일뿐이며, PDF 하나를 제외하면 원격이 상위집합이다.

세 소스 충돌은 사실상 **하나의 설계 결정**이었다 — AX-MES 를 AX-Platform 에 결합할지(로컬),
단독 배포 가능하게 할지(원격). 원격안을 채택했다. Vercel 빌드 실패를 실제로 해결했고,
`preset` 이 존재하면 그대로 사용하므로 Design System SSOT 원칙도 유지된다.

> 병합 커밋: `18d8dfe` (부모 `9371b5b` + `8c87b5e`) → main `d0ebeab`

#### Windows clone 불가 문제 (병합 중 발견)

`origin/main` 은 **Windows 에서 clone 자체가 불가능한 상태였다.**

```
error: invalid path 'MES 화면(UI:UX)정의서.pdf'
fatal: unable to checkout working tree
```

파일명의 콜론(`:`)은 Windows 금지 문자다. 이 파일 하나 때문에 작업트리 전체가
체크아웃에 실패해, 모든 파일이 삭제 상태로 보였다.
`MES 화면(UI_UX)정의서.pdf` 를 정본으로 유지하고 콜론 버전은 추적 해제했다.
`.gitignore` 에 재발 방지 주의사항을 명시했다.

아울러 원격에 추적되던 `api-ai/__pycache__/main.cpython-312.pyc` 를 추적 해제하고
`__pycache__/`, `*.py[cod]`, `.venv/` 를 무시 목록에 추가했다.

**검증**: 병합 후 AX-MES 단독 clone 및 AX-Portal 전체 clone 모두 정상 (12/12).

### 6-5. 부모 저장소에서 제거된 항목

- `AX-Portal_Handoff.zip` — 이행용 아카이브, 역할 종료 (`*.zip` gitignore 처리)
- `harness_backup/global_codex/computer-use/Codex Computer Use.app/**` — macOS 전용 앱 번들.
  코드서명(`_CodeSignature`)과 260자 초과 경로 때문에 Windows 복사 과정에서 이미 유실되었다.
  **사용자 작업물이 아니라 재설치 가능한 프로그램**이며, macOS 원본 PC 에는 그대로 남아 있다.

### 6-6. 부모 저장소 이력 정리 (2회 rewrite)

부모 저장소 `greeme99/AX-Portal` 은 **원격이 비어 있었다**(한 번도 push 성공한 적 없음).
원인과 조치는 다음과 같다.

**(1) 자격증명 노출** — `harness_backup/global_claude/projects/` 에 타 프로젝트
(thesis-guide-app, AX-CT-DYEP, Design-Master)의 Claude 대화 로그 9개(6.5MB)가 추적되고 있었고,
그중 하나에 대화 중 붙여넣은 **실제 Google API 키(AIzaSy…)** 가 포함되어 있었다.
전체 커밋 3개 모두에 존재해 단순 삭제로는 해결되지 않았다.

**(2) GitHub 100MB 파일 제한** — 아래 3개가 push 를 거부당하고 있었다.

| 파일 | 크기 |
|---|---|
| `AX-Portal_Handoff.zip` | 584 MB |
| `harness_backup/global_codex/plugins/.plugin-appserver/codex` | 258 MB |
| `harness_backup/global_codex/packages/standalone/current/bin/codex` | 248 MB |

**조치**: `git filter-repo` 로 아래 경로를 전체 이력에서 제거했다.
한 번도 push 된 적이 없어 **다른 사람에게 영향이 없는 시점**에 정리했다.

- `harness_backup/global_claude/projects/` (타 프로젝트 대화로그 + API 키)
- `AX-Portal_Handoff.zip` (이행 완료로 역할 종료)
- `harness_backup/global_codex/packages/`, `plugins/.plugin-appserver/`, `computer-use/`
  (macOS aarch64 전용 Codex 바이너리 — Windows 에서 무용, 재설치 가능)

**보존된 항목**: 하네스의 실제 가치인 설정은 그대로 유지된다 —
`global_codex/config.toml`, `rules/`, `skills/`(58개), `global_claude/`, `global_gemini/`.

> 사전 백업: `_pre-rewrite-backup.bundle` (813MB, gitignore 처리).
> 정리 결과에 문제가 없다고 판단되면 삭제해도 된다.
> 복원이 필요하면 `git clone _pre-rewrite-backup.bundle 복원폴더` 로 이전 이력을 꺼낼 수 있다.

### 6-7. 재현성 검증 (통과)

`scripts-win\verify-clone.ps1` — 임시 폴더에 실제로 clone 하여 12개 서브모듈이
모두 채워지는지 확인한다. **12/12 통과.**

```powershell
powershell -ExecutionPolicy Bypass -File scripts-win\verify-clone.ps1
```

> 최초 검증에서 AX-MES 가 실패했다. 부모의 gitlink 가 로컬에만 있는 커밋(9371b5b)을
> 가리켰기 때문이다. 해당 커밋을 원격 브랜치 `windows-migration-wip` 로 push 해
> 해결했다 — 6-4 의 병합이 끝나면 main 으로 정리하면 된다.

---

## 7. 최종 상태

| 항목 | 상태 |
|---|---|
| 12개 모듈 원격 저장소 | 전부 **Private** 확보 |
| 미커밋 작업 | 전부 커밋 완료 (유실 위험 해소) |
| `.gitmodules` | 12개 등록 완료 |
| 신규 clone 재현성 | **12/12 통과** |
| 서버 기동 | 10/10 HTTP 200 |
| AX-MES main 병합 | **완료** (6-4) |

### 남은 작업

1. **Google API 키 재발급 권장** — 이력에서는 제거했으나, 해당 키가 여러 PC 에 복사된
   파일에 평문으로 존재했으므로 재발급이 안전하다
2. **`AX-Platform/platform/infra/keycloak/seed-temp-credentials.sh`** — 임시 계정 비밀번호가
   하드코딩되어 있다. Private 저장소이나 운영 전환 전 환경변수로 분리 권장
3. `LongPathsEnabled=1` (4-1)
4. `_pre-rewrite-backup.bundle` 삭제 (검증 완료 후)

---

## 8. Windows 정본화 (2026-08-31 3차)

macOS 절차만 안내하던 문서를 Windows 기준으로 전환하고, 누락되어 있던
Windows 스크립트를 보완했다.

### 8-1. 신규 작성 스크립트

| 스크립트 | 내용 |
|---|---|
| `scripts-win/restore_env.ps1` | **하네스 복원 — 최대 공백이었다.** `.sh` 만 있어 신규 Windows PC 에서는 `~/.claude`·`~/.codex`·`~/.gemini` 복원이 아예 불가능했다 |
| `scripts-win/init-agents.ps1` | Claude Agent 구조 초기화 (`init-agents.sh` 이식) |
| `scripts-win/init-codex.ps1` | Codex 프로젝트 지침 초기화 (`init-codex.sh` 이식) |

**`restore_env.ps1` 은 원본 `.sh` 보다 안전장치를 추가했다.**
원본은 `cp -R` 로 기존 전역 설정을 그대로 덮어썼다. Windows 판은:

- 기존 설정이 있으면 **덮어쓰기 전에 자동 백업** (`.claude.bak-yyyyMMdd-HHmmss`)
- `-WhatIf` 미리보기 지원
- `-NoBackup` 으로 백업 생략 가능
- macOS 전용 Codex 바이너리는 저장소에서 제외되었으므로 복원 대상이 아님을 명시
  (Codex CLI 본체는 각 PC 에서 재설치)

검증(`-WhatIf`): Claude 495 / Codex 985 / Gemini 145 파일 복원 대상 확인.
**실제 복원은 실행하지 않았다** — 현재 PC 의 전역 설정이 정상 동작 중이므로 덮어쓸 이유가 없다.

`init-codex.ps1` 검증: 기존 `AGENTS.md` 는 덮어쓰지 않고 `[유지]` 처리,
경로 조작 인자(`../evil`)는 차단 확인.

### 8-2. 문서 정본 전환

| 문서 | 변경 |
|---|---|
| `HANDOFF_CONTEXT.md` §3 | **§3-A Windows(정본)** / §3-B macOS·Linux·WSL / §3-C 복원 검증 으로 재구성. `--recurse-submodules` 필수 표기, Python 3.12 요구사항, LongPathsEnabled 안내 추가 |
| `README.md` | 구조 트리에 `scripts-win/` 10종 반영, Quick Start 를 Windows 우선으로 재작성 |
| `checklist.md` | 1차(macOS 패키징) / 2차(Windows 이행) / 잔여 조치로 재구성 |

### 8-3. `.sh` 스크립트 처리 — 보존

`.sh` 4종(`restore_env` / `start-all-servers` / `init-agents` / `init-codex`)은 **삭제하지 않았다.**
WSL·Docker·CI(GitHub Actions 리눅스 러너)에서 계속 쓸모가 있고, 삭제해도 얻는 이득이 없다.
README 구조 트리에 `(macOS/Linux/WSL 용 — 보존)` 으로 명시했다.

> 단, `start-all-servers.sh` 는 워크스페이스 경로가 하드코딩(`WS=/Users/greeme/...`)되어 있어
> 사용 전 수정이 필요하다. Windows 판(`start-all-servers.ps1`)은 스크립트 위치 기준으로 자동 산출한다.

### 8-4. 정리 완료

- `AX-Portal-clonetest` (검증용 clone) 삭제
- `_pre-rewrite-backup.bundle` (776MB)은 **보존** — 사용자 확인 후 삭제 예정

### 8-5. 고아 gitlink 2건 추가 발견 및 등록

신규 clone 후 `git submodule status` 에서 오류가 났다.

```
fatal: no submodule mapping found in .gitmodules for path
       'harness_backup/global_claude/plugins/marketplaces/harness-marketplace'
```

`harness_backup` **내부에도** gitlink 만 있고 정의가 없는 항목이 2건 더 있었다.
둘 다 사용자 자산이 아니라 Claude/Codex 가 설치한 서드파티 저장소다.

| 경로 | 원격 | 크기 |
|---|---|---|
| `harness_backup/global_claude/plugins/marketplaces/harness-marketplace` | `revfactory/harness` | 19 MB |
| `harness_backup/global_codex/vendor_imports/skills` | `openai/skills` | 7.5 MB |

`.gitmodules` 에 정식 등록했다(총 14개). 삭제 대신 등록을 택한 이유는,
`restore_env.ps1` 이 `.claude` 를 복원할 때 마켓플레이스까지 온전히 갖춰지는 편이
새 PC 에서 바로 쓸 수 있기 때문이다.

### 8-6. macOS 절대경로 자동 교정

`harness_backup/global_claude/plugins/known_marketplaces.json` 의 `installLocation` 이
`/Users/greeme/.claude/...` 로 박혀 있었다. macOS 에서 만든 백업이라 당연한 결과지만,
Windows 에 그대로 복원하면 잘못된 경로가 남는다.

`restore_env.ps1` 에 **복원 시점 자동 교정** 단계를 추가했다.

- `"installLocation"` 값 **하나만** 정규식으로 잡아 현재 `%USERPROFILE%` 경로로 치환
- 경로 구분자도 `\` 로 통일하고, JSON 이스케이프(`\\`)를 유지
- **전체 `/` 치환은 하지 않는다** — repo URL(`https://github.com/...`)까지 망가진다

검증 결과:

```
"installLocation": "C:\\Users\\0208m\\.claude\\plugins\\marketplaces\\harness-marketplace"
"url": "https://github.com/revfactory/harness.git"    <- URL 보존
JSON 유효: True
```

> 이 교정은 **복원 대상 파일에만** 적용된다. 저장소 안의 백업 원본은 그대로 두므로
> macOS 로 복귀해도 문제가 없다.
