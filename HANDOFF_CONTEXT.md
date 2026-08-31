# AX-Portal 이어서 개발하기 컨텍스트 가이드

이 문서는 다른 PC에서 AX-Portal (Enterprise Digital Platform for Electronics Manufacturing) 개발을 이어서 수행할 때 필요한 전체 개발 정보와 Claude/Codex 지침 및 하네스 설정에 대한 종합 가이드입니다.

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

> **2026-08-31 기준 정본은 Windows 입니다.** macOS/Linux 절차는 §3-B 참고.

### 3-A. Windows (정본)

#### 1단계. Repository Clone

서브모듈 12개가 함께 받아지도록 `--recurse-submodules` 를 반드시 붙입니다.

```powershell
git clone --recurse-submodules https://github.com/greeme99/AX-Portal.git
cd AX-Portal
```

> 이미 `--recurse-submodules` 없이 clone 했다면: `git submodule update --init --recursive`

#### 2단계. 하네스 복원

`harness_backup` 의 전역 설정을 `%USERPROFILE%\.claude`, `.codex`, `.gemini\config` 로 복원합니다.
기존 설정이 있으면 자동 백업(`*.bak-<타임스탬프>`)한 뒤 덮어씁니다.

```powershell
powershell -ExecutionPolicy Bypass -File scripts-win\restore_env.ps1 -WhatIf   # 미리보기
powershell -ExecutionPolicy Bypass -File scripts-win\restore_env.ps1
```

#### 3단계. 의존성 설치

툴체인 점검 → Node 워크스페이스 7종 설치 → Prisma Client 생성 → Python 가상환경 생성까지 일괄 수행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File scripts-win\setup-windows.ps1
```

> **사전 요구**: Node 20+ , Git , **Python 3.12** (`py -3.12`).
> Python 3.13+ 은 `psycopg2-binary` 등 휠이 없어 실패합니다. `winget install Python.Python.3.12`

#### 4단계. 환경 검증

```powershell
powershell -ExecutionPolicy Bypass -File scripts-win\verify-windows.ps1
```

#### 5단계. 전체 서비스 구동

```powershell
powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1
powershell -ExecutionPolicy Bypass -File scripts-win\healthcheck.ps1      # 상태 확인
powershell -ExecutionPolicy Bypass -File scripts-win\stop-all-servers.ps1 # 중지
```

일부만 띄우려면: `... start-all-servers.ps1 -Only MES,PLM -NoBrowser`

#### Windows 사전 설정 (권장)

pnpm 은 경로가 길어 260자 제한에 걸리기 쉽습니다. **관리자 PowerShell** 에서 1회 실행 후 재부팅:

```powershell
New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force
```

---

### 3-B. macOS / Linux / WSL

기존 `.sh` 스크립트를 그대로 사용합니다. (WSL·Docker·CI 용으로 계속 유지합니다)

```bash
git clone --recurse-submodules https://github.com/greeme99/AX-Portal.git
cd AX-Portal
chmod +x restore_env.sh && ./restore_env.sh
./start-all-servers.sh
```

> `start-all-servers.sh` 는 워크스페이스 경로가 하드코딩되어 있으므로 사용 전 `WS=` 변수를 자신의 경로로 수정해야 합니다.

---

### 3-C. 복원이 제대로 됐는지 확인

임시 폴더에 실제로 clone 해서 서브모듈 12개가 모두 채워지는지 검증합니다.

```powershell
powershell -ExecutionPolicy Bypass -File scripts-win\verify-clone.ps1
```

---

## 4. 하네스 및 개발 원칙
- **Business First**: 기술보다 Business Process와 Architecture를 우선하여 설계합니다.
- **수행 원칙**: 최소 클릭, 최대 효율 원칙을 준수합니다.
- **단순성 및 외과적 변경**: 과설계를 지양하고 요청 범위 내 최소 코드 변경을 유지합니다.
