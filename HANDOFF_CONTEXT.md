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

다른 PC 환경에서 프로젝트를 가져와 개발 환경과 하네스를 즉시 재구성하는 절차입니다.

### 1단계. Repository Clone
```bash
git clone https://github.com/greeme99/AX-Portal.git
cd AX-Portal
```

### 2단계. 복원 스크립트 실행
아래 명령어를 실행하면 `harness_backup` 폴더에 패키징된 전역 설정이 새 PC의 `~/.claude`, `~/.codex`, `~/.gemini/config` 경로로 자동 복원됩니다.
```bash
chmod +x restore_env.sh
./restore_env.sh
```

### 3단계. (선택사항) 압축 파일 활용
만약 Git repository를 직접 Clone하지 않고 압축 파일로 전달받은 경우 `AX-Portal_Handoff.zip` 파일의 압축을 해제한 후 동일하게 `./restore_env.sh`를 실행하면 됩니다.

### 4단계. 전체 서비스 서버 구동
```bash
./start-all-servers.sh
```

---

## 4. 하네스 및 개발 원칙
- **Business First**: 기술보다 Business Process와 Architecture를 우선하여 설계합니다.
- **수행 원칙**: 최소 클릭, 최대 효율 원칙을 준수합니다.
- **단순성 및 외과적 변경**: 과설계를 지양하고 요청 범위 내 최소 코드 변경을 유지합니다.
