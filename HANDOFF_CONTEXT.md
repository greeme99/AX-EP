# AX-EP 이어서 개발하기 컨텍스트 가이드

이 문서는 다른 PC에서 AX-EP (Enterprise Digital Platform for Electronics Manufacturing) 개발을 이어서 수행할 때 필요한 전체 개발 정보와 Claude/Codex 지침 및 하네스 설정에 대한 종합 가이드입니다.

---

## 1. 프로젝트 개요 및 Enterprise Architecture

본 프로젝트는 단순 Legacy ERP 업그레이드가 아니라, 전자제조기업의 전체 가치 사슬을 통합하는 Enterprise Digital Platform 구축 프로젝트입니다.

### Core Business Domains (11개 핵심 모듈)
- **AX-Platform**: 디지털 플랫폼 공통 하반, 프론트엔드/백엔드 공유 패키지 및 공통 서비스
- **AX-CRM**: 고객 관계 관리 및 영업 파이프라인
- **AX-PLM**: 제품 수명주기 관리 (독립 Core Domain)
- **AX-R&D**: 연구개발 및 기술 자산 관리
- **AX-PP_MRP**: 수요 예측, S&OP, MPS, MRP 통합 생산 계획
- **AX-SCM**: 구매 및 공급망 관리
- **AX-ERP**: 모듈별 업무 백본 및 통합 재무/자산 관리
- **AX-MES**: 제조 실행 시스템 및 실시간 공정 제어
- **AX-QMS**: 품질 관리 및 분석
- **AX-WMS**: 창고 및 물류 관리
- **AX-EIS**: 경영진 의사결정 지원 BI 시스템

---

## 2. Claude & Codex 지침 및 하네스 설정 구조

이어서 개발을 수행할 때 AI 에이전트들이 동일한 맥락과 제약조건을 유지할 수 있도록 전역(Global) 및 프로젝트(Project) 설정이 다음과 같이 구성되어 있습니다.

### Claude 설정
- **Global Claude**: `~/.claude/` (`CLAUDE.md`, `settings.json`, `agents/`, `skills/`, `plugins/`, `hooks/`)
- **Project Claude**: `CLAUDE.md`, `global/.claude/`, `.agent-templates/`, `init-agents.sh`

### Codex 설정
- **Global Codex**: `~/.codex/` (`config.toml`, `rules/`, `skills/`, `plugins/`, `ambient-suggestions/`, `memories/`)
- **Project Codex**: `AGENTS.md`, `.codex-templates/`, `codex-support/`, `init-codex.sh`

### Gemini / Antigravity 설정
- **Global Gemini**: `~/.gemini/config/` (`skills/`, `mcp_config.json`, `plugins/`)

---

## 3. 다른 PC에서 이어서 개발하기 (복원 절차)

다른 PC 환경에서 프로젝트를 가져와 개발 환경과 하네스를 즉시 재구성하는 절차입니다.

### 1단계. Repository Clone
```bash
git clone https://github.com/greeme99/AX-EP.git
cd AX-EP
```

### 2단계. 복원 스크립트 실행
아래 명령어를 실행하면 `harness_backup` 폴더에 패키징된 전역 설정이 새 PC의 `~/.claude`, `~/.codex`, `~/.gemini/config` 경로로 자동 복원됩니다.
```bash
chmod +x restore_env.sh
./restore_env.sh
```

### 3단계. (선택사항) 압축 파일 활용
만약 Git repository를 직접 Clone하지 않고 압축 파일로 전달받은 경우 `AX-EP_Handoff.zip` 파일의 압축을 해제한 후 동일하게 `./restore_env.sh`를 실행하면 됩니다.

### 4단계. 전체 서비스 서버 구동
```bash
./start-all-servers.sh
```

---

## 4. 하네스 및 개발 원칙
- **Business First**: 기술보다 Business Process와 Architecture를 우선하여 설계합니다.
- **수행 원칙**: 최소 클릭, 최대 효율 원칙을 준수합니다.
- **단순성 및 외과적 변경**: 과설계를 지양하고 요청 범위 내 최소 코드 변경을 유지합니다.

---

## 5. Windows 환경에서 이어서 개발하기 (macOS → Windows 이관)

3장의 절차는 macOS/Linux 기준이다. Windows PC에서 이어받을 때는 아래를 따른다.

### 5.1 Git 설정 정규화 (필수, 최초 1회)
macOS에서 커밋된 실행 비트(100755)와 LF 줄바꿈이 Windows 체크아웃에서 "전체 파일 수정됨"으로 잘못 보이는 문제를 없앤다.
루트 저장소와 각 모듈 하위 저장소 모두에 적용한다.

```powershell
git config core.fileMode false
git config core.longpaths true
git config core.autocrlf false
```

> `core.longpaths true`는 `harness_backup` 안의 macOS `.app` 번들처럼 260자를 넘는 경로 때문에 필요하다.
> 줄바꿈 정책은 저장소의 `.gitattributes`가 고정한다 (기본 LF, `*.ps1`/`*.cmd`/`*.bat`만 CRLF).

### 5.2 의존성 재설치 (필수)
macOS에서 받은 `node_modules`에는 `@next/swc-darwin-arm64`, `@esbuild/darwin-arm64` 같은
플랫폼 전용 네이티브 바이너리가 들어 있어 Windows에서 동작하지 않는다. 반드시 다시 설치한다.

```powershell
cd AX-PP_MRP;            npm ci
cd ..\AX-MES\mes-portal; npm ci
cd ..\..\AX-Platform\platform; pnpm install
cd '..\..\AX-R&D';      pnpm install
cd ..\AX-SCM;            pnpm install
```

AX-PP_MRP는 Prisma Client가 `node_modules` 안에 생성되므로 재설치 후 반드시 다시 생성한다.
(생략하면 3006이 `@prisma/client did not initialize yet` 으로 HTTP 500을 반환한다.)

```powershell
cd AX-PP_MRP; npx prisma generate
```

### 5.3 AX-ERP Python 가상환경 재생성 (필수)
기존 `.venv`는 macOS pyenv 3.12로 만들어져 `bin/` 레이아웃이며 Windows에서 쓸 수 없다.

```powershell
cd AX-ERP\prototype
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

### 5.4 전체 서버 구동
Windows에서는 `start-all-servers.sh` 대신 PowerShell 판을 쓴다.
서비스와 포트 구성은 macOS 판과 동일하며, 워크스페이스 경로는 스크립트 위치에서 자동으로 잡는다.

```powershell
.\start-all-servers.ps1     # 구동
.\stop-all-servers.ps1      # 종료
```

### 5.5 `restore_env.sh`는 Windows에서 실행하지 않는다
이 스크립트는 `harness_backup/`(구 macOS PC의 전역 설정)을 `~/.claude`, `~/.codex`, `~/.gemini/config`로
덮어쓴다. Windows PC에 이미 정상 동작하는 전역 하네스가 있다면 그것을 파괴한다.
필요한 항목만 `harness_backup/`에서 골라 수동으로 복사한다.

### 5.6 서비스 · 포트 맵
| 포트 | 서비스 | 경로 | 실행 |
|---|---|---|---|
| 3000 | MES 포털 | `AX-MES/mes-portal` | npm run dev |
| 3001 | PLM 워크벤치 | `AX-Platform/platform/apps/plm-web` | npm run dev |
| 3002 | WMS 워크벤치 | `AX-Platform/platform/apps/wms-web` | npm run dev |
| 3003 | CRM 워크벤치 | `AX-Platform/platform/apps/crm-web` | npm run dev |
| 3004 | QMS 워크벤치 | `AX-Platform/platform/apps/qms-web` | npm run dev |
| 3006 | PP/MRP | `AX-PP_MRP` | npm run dev -- -p 3006 |
| 3007 | R&D Web | `AX-R&D/apps/web` | npm run dev -- -p 3007 |
| 3009 | SCM Web | `AX-SCM/apps/web` | npm run dev |
| 3010 | All-in-One 포털 | `AX-EIS` | python -m http.server 3010 |
| 8000 | ERP API | `AX-ERP/prototype` | uvicorn app.main:app |
