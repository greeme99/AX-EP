# Enterprise Digital Platform (AX-EP) & Multi-Agent Workspace

본 프로젝트는 전자제조기업의 전체 가치 사슬을 통합하는 **AX-EP (Enterprise Digital Operating System)** 플랫폼 및 **Claude / Codex Multi-Agent 하네스 시스템**입니다.

---

## 1. 프로젝트 개요 및 도메인 구성

본 플랫폼은 전자제조기업의 11개 핵심 업무 도메인을 End-to-End로 통합하여 실시간 운영 및 AI 기반 의사결정을 지원합니다.

### 11개 핵심 서비스 모듈
- **AX-Platform**: 공통 프론트엔드/백엔드 공유 패키지, 인증 및 공통 서비스 하반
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

## 2. Multi-Agent & Codex 하네스 구조

Planner → Executor → Evaluator 3-Agent 워크플로우와 Codex TF 가버넌스 지침이 상호 보완적으로 작동하도록 설계되어 있습니다.

```
workspace/
├── CLAUDE.md                    전역 코딩 규칙 및 지침
├── AGENTS.md                    Codex/LLM 코딩 실수 방지 10조 및 TF 규칙
├── HARNESS.md                   하네스 연동 및 가버넌스 가이드
├── HANDOFF_CONTEXT.md           이어서 개발하기 컨텍스트 및 모듈 가이드
├── SESSION_HANDOFF.md           세션 핸드오프 정보 및 이행 기록
├── restore_env.sh               타 PC 전역/프로젝트 환경 복원 스크립트
├── start-all-servers.sh         전체 서비스 모듈 통합 실행 스크립트 (macOS/Linux)
├── start-all-servers.ps1        전체 서비스 모듈 통합 실행 스크립트 (Windows)
├── stop-all-servers.ps1         전체 서비스 종료 스크립트 (Windows)
├── init-agents.sh               Claude Agent 구조 초기화 스크립트
├── init-codex.sh                Codex Project 지침 초기화 스크립트
├── harness_backup/              Claude/Codex/Gemini 전역 및 프로젝트 설정 백업
├── .agent-templates/            Claude Agent 공통 템플릿
├── .codex-templates/            Codex Agent 공통 템플릿
├── codex-support/               Codex 틱/검수 헬퍼 가드 스크립트
├── Project_document/            아키텍처 설계서, ADR, 도메인 사양서
└── <AX-Module>/                 각 업무 도메인별 개별 시스템 모듈
    ├── CLAUDE.md                모듈별 스택 및 지침
    ├── AGENTS.md                모듈별 Codex 규칙
    └── domains/<domain>/
        ├── context.md           도메인 범위 정의
        ├── task-plan.md         태스크 계획
        ├── checklist.md         진행 상황 체크리스트
        └── context-notes.md     작성 결정 로그
```

---

## 3. 최근 핸드오프 패키징 작업 내용 요약

다른 PC에서도 동일한 에이전트 지침과 하네스 설정 환경에서 연속적으로 개발할 수 있도록 다음 백업 및 컨텍스트 구성을 완료했습니다.

1. **Claude/Codex/Gemini 전역 및 프로젝트 설정 집계 (`harness_backup/`)**
   - Claude Global (`~/.claude/` 지침, agents, hooks, skills, plugins)
   - Codex Global (`~/.codex/` config.toml, rules, skills, ambient-suggestions, memories)
   - Gemini Global (`~/.gemini/config/` skills, mcp_config.json)
   - Workspace 레벨 지침 및 하네스 템플릿 일체

2. **자동 환경 복원 스크립트 구현 (`restore_env.sh`)**
   - 백업된 지침을 새 PC의 사용자 홈 디렉터리로 복사/동기화하는 자동화 스크립트 제공

3. **이어서 개발하기 가이드 문서 보강**
   - `HANDOFF_CONTEXT.md` 및 `SESSION_HANDOFF.md` 작성을 통한 E2E 모듈 상태 공유

4. **아카이브 압축 및 GitHub 저장소 동기화**
   - 전체 핸드오프 아카이브 패키지 `AX-EP_Handoff.zip` (151MB) 생성
   - GitHub 원격 저장소 (`https://github.com/greeme99/AX-EP.git`) 푸시 완료

---

## 4. 다른 PC에서 이어받아 개발하는 방법 (Quick Start)

새로운 PC에서 프로젝트를 다운로드하고 개발 환경 및 하네스 지침을 복원하는 단계입니다.

### 1단계. GitHub Repository Clone
```bash
git clone https://github.com/greeme99/AX-EP.git
cd AX-EP
```

### 2단계. 복원 스크립트 실행 (원클릭 환경 복구)
아래 명령어를 실행하면 `harness_backup` 폴더의 지침 및 전역 설정이 새 PC의 `~/.claude`, `~/.codex`, `~/.gemini/config` 경로로 자동 설정됩니다.
```bash
chmod +x restore_env.sh
./restore_env.sh
```

### 3단계. 서비스 서버 구동 및 개발 재개
```bash
./start-all-servers.sh
```

> **Windows PC에서 이어받는 경우**: 위 1~3단계는 macOS/Linux 기준이다.
> Windows에서는 `restore_env.sh`를 실행하지 말고 (기존 전역 하네스를 덮어쓴다),
> `HANDOFF_CONTEXT.md`의 **5장 "Windows 환경에서 이어서 개발하기"**를 따른다.
> 요약: `git config core.fileMode false` 등 Git 정규화 → `node_modules`/`.venv` 재설치
> (macOS 네이티브 바이너리는 Windows에서 동작하지 않음) → `.\start-all-servers.ps1` 구동.

### 4단계. Agent & Codex 세션 시작
- **Claude 세션**: 작업하려는 모듈 디렉터리(예: `AX-WMS`)에서 Claude를 실행하면 상위 `CLAUDE.md`와 계층별 지침이 자동 병합됩니다.
- **Codex 세션**: 모듈 내부의 `AGENTS.md` 및 `.codex-templates` 기준선을 바탕으로 개발 작업을 이어받아 수행합니다.

---

## 5. 핵심 개발 및 수용 원칙

- **Business First**: 기술보다 비즈니스 프로세스와 아키텍처를 우선합니다.
- **최소 클릭 최대 효율**: 불필요한 단계를 배제하고 최적화된 하위 단위 태스크로 수행합니다.
- **단순성 및 외과적 변경**: 과설계를 금지하며 요청된 범위 내에서 최소한의 코드 변경을 유지합니다.
