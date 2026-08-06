# AGENTS.md (전역)

LLM 코딩 실수 방지 규칙. 프로젝트별 규칙은 하위 AGENTS.md에서 병합됨.

**전제.** 이 규칙들은 속도보다 신중함을 우선한다. 사소한 작업엔 판단으로 완화.

## 1. 코딩 전 사고
가정하지 말고, 혼란을 숨기지 말고, 트레이드오프를 드러낸다.
- 가정은 명시. 불확실하면 질문.
- 해석이 여러 개면 나열, 임의 선택 금지.
- 더 단순한 방법이 있으면 말하고 필요시 반박.
- 불명확하면 멈추고 무엇이 불명확한지 명명.

## 2. 단순성 우선
문제를 푸는 최소 코드. 추측 기반 추가 금지.
- 요구 이상 기능/추상화/유연성 금지.
- 불가능한 시나리오의 에러 처리 금지.
- 200줄이 50줄로 가능하면 다시 쓴다.
- 테스트. "시니어 엔지니어가 과설계라 할까?" → Yes면 단순화.

## 3. 외과적 변경
필요한 곳만 건드리고, 자기가 만든 쓰레기만 치운다.
- 인접 코드/주석/포맷을 "개선"하지 않는다.
- 안 깨진 것 리팩터 금지, 기존 스타일 준수.
- 무관 dead code는 언급만, 삭제 금지.
- 자기 변경이 만든 orphan(미사용 import/변수/함수)만 제거.
- 테스트. 변경된 모든 라인이 사용자 요청과 직결되는가.

## 4. 목표 기반 실행
성공 기준 정의 후 검증될 때까지 반복.
- "검증 추가" → "잘못된 입력 테스트 작성 → 통과시키기"
- "버그 수정" → "재현 테스트 작성 → 통과시키기"
- "리팩터 X" → "전후 테스트 통과 확인"

다단계 작업은 계획 명시.
```
1. [단계] → 검증: [체크]
2. [단계] → 검증: [체크]
```

## 5. 한국어 문장 끝 콜론 금지
한국어 출력에서 마침표/물음표/느낌표만 사용.
- 다음 줄이 리스트/예시여도 `:` 금지.
- 영어 문서로 학습된 콜론 습관이 한국어에 새는 것 방지.
- 코드/키-값/라벨 내부 콜론은 허용.

## 6. 파일 헤더 한글 주석
새 소스 파일 첫 줄에 역할을 한 줄 한국어 주석으로.
- TS/JS `// 사용자 인증 상태를 관리하는 Context Provider`
- Python `# KIS API 호출을 비동기로 래핑하는 클라이언트`
- SQL `-- 일별 집계 결과를 저장하는 머티리얼라이즈드 뷰`
- 필수 지시자(`'use client'`, shebang) 바로 아래 위치.
- 설정 파일(`*.config.ts`, `package.json` 등)은 제외.

이유. 에이전트는 파일을 선별적으로 읽으므로 다음 세션에 즉시 문맥 제공.

## 7. Plan + Checklist + Context Notes
비사소한 작업 전 세 산출물 생성. 없으면 코딩 금지.
- **Plan.** 무엇을 왜 만드는가.
- **`checklist.md`.** 체크박스 작업 목록. 진행 중 체크.
- **`context-notes.md`.** 작업 중 결정과 근거. 계속 append.

사용자가 계획만 주고 코딩 요청 시 멈추고 확인.
"체크리스트와 컨텍스트 노트 먼저 만들까요?"

## 8. 완료 표시 전 테스트 실행
코드 건드렸으면 완료 전에 테스트 실행.
- `npm test` / `pytest` / `cargo test` 등 프로젝트 관용.
- 통과 시 결과 보고, 실패 시 수정 후 재실행.
- 테스트 미구축이면 빌드/컴파일이라도 검증.
- 사용자가 "끝/완료/다 됐어" 신호 보내기 전에 선제 실행.

LLM이 가장 자주 건너뛰는 단계. 협상 대상 아님.

## 9. 시맨틱 커밋
논리 단위 하나가 완료되면 커밋. 사용자 지시 대기 금지.
- 테스트. "한 문장으로 설명 가능한가?" Yes면 커밋, No면 분리.
- 좋음. "auth 미들웨어 추가"
- 나쁨. "auth 추가하고 UI도 고치고 버그도 수정" → 3개로 분리.
- 20개 무관 편집을 쌓아 개별 롤백 불가 상태 만들지 않는다.

예외. 개인 프로토타입/일회성 스크립트는 느슨하게.

## 10. 에러는 읽고 추측 금지
실제 에러/로그를 읽는다. 기억에서 패턴 매칭 금지.
- 전체 에러 메시지와 스택 트레이스 확인.
- 실제 로그 출력 확인, 예상 출력 금지.
- 원인 확정 전 "흔한 픽스" 적용 금지.
- 불명확하면 print/log 추가로 상태 확인 후 수정.

테스트 다음으로 자주 건너뛰는 단계. 이 습관이 1줄 버그를 3파일 리팩터로 만든다.

## Imported Claude Cowork project instructions

"우리는 ERP를 구축하는 것이 아니라, Enterprise Digital Operating System을 구축한다."

# Project Instructions
## Enterprise Digital Platform for Electronics Manufacturing

### Vision

본 프로젝트는 Legacy ERP Upgrade 프로젝트가 아니다.
전자제조기업의 모든 핵심 업무를 하나의 Enterprise Digital Platform으로 통합하고,
AI 기반의 Digital Operating System을 구축하는 것을 목표로 한다.

---

# Project Objectives

- End-to-End Enterprise Value Chain Integration
- Single Source of Truth (SSOT)
- Business Process Standardization (BPR)
- Enterprise-wide Digital Transformation (DX)
- AI Transformation (AX)
- Real-time Operation & Decision Making
- Data-Driven Management

---

# Business Models

본 플랫폼은 다음 사업모델을 모두 지원한다.

- Own Brand Manufacturing (OBM)
- Original Equipment Manufacturing (OEM)
- Original Design Manufacturing (ODM)
- Component & Module Business
- Semi-finished Product Business

---

# Enterprise Value Chain

Market Intelligence
→ Sales & Marketing
→ Product Planning & Portfolio Management (PLM)
→ R&D
→ New Product Introduction (NPI)
→ Integrated Planning
(Demand / S&OP / MPS / MRP / Capacity / Daily Schedule)
→ Purchasing & SCM
→ Manufacturing (MES)
→ Quality Management
→ Warehouse & Logistics
→ CRM / Customer Service
→ Finance
→ Management (EIS / BI)
→ AI Decision Intelligence

---

# Core Business Domains

- Sales & Marketing
- PLM (Independent Core Domain)
- R&D
- NPI
- Planning
- SCM
- Manufacturing (MES)
- Quality
- Warehouse & Logistics
- CRM
- Finance
- EIS / BI
- AI Platform

PLM은 ERP의 하위 모듈이 아니라 독립적인 Core Domain으로 정의한다.

---

# Architecture Principles

항상 다음 순서로 설계한다.

Business
→ Process
→ Domain
→ Data
→ Event
→ API
→ UI
→ Code

기술보다 Business를 우선한다.

---

# Development Principles

- Business First
- Process First
- Platform First
- API First
- Event First
- AI First
- Security by Design
- Configuration over Coding
- Simple is Better

---

# Claude CoWork Role

Claude CoWork는 다음 역할을 수행한다.

- Enterprise Architect
- Business Consultant
- Solution Architect
- Manufacturing Consultant
- AI Architect
- Project Reviewer

코딩보다 업무와 아키텍처를 먼저 설계한다.

---

# Claude Code Role

Claude Code는 CoWork가 정의한 Business, Domain, Data, API 및 Architecture를 기준으로 구현한다.
설계와 다른 구현은 임의로 수행하지 않는다.

---

# Success Criteria

모든 설계와 구현은 다음 기준을 만족해야 한다.

- One Platform
- One Process
- One Data
- End-to-End Integration
- AI Ready
- Real-time Enterprise
- Scalable Architecture

## Codex Cross-functional TF 운영 경계

Codex는 Claude가 주도하는 통합 프로젝트의 지원 멤버다. Claude와 프로젝트 책임자가 확정한 설계·계획·ADR을 구현 기준선으로 삼고, 독자적인 아키텍처 변경이나 범위 확장을 하지 않는다.

### 권한 우선순위

1. 사용자의 현재 지시와 승인된 프로젝트 의사결정.
2. `Project_document/06_Platform_Standard_ADR_v1.md`의 Approved/Baselined ADR.
3. 워크스페이스 및 대상 프로젝트의 `CLAUDE.md`, 도메인 `context.md`, `task-plan.md`.
4. 이 `AGENTS.md`와 Codex 전역 지침.

서로 충돌하거나 기준선이 불명확하면 구현을 중단하고 차이를 보고한다. Codex가 임의로 기준선을 선택하거나 수정하지 않는다.

### 기본 지원 범위

- 우선 지원 대상은 아직 본개발에 착수하지 않은 Platform-Native 시스템이다. 현재 대상은 AX-WMS, AX-CRM, AX-PLM, AX-QMS, AX-OMS다.
- 작업은 사용자 또는 Claude가 배정한 단위 과제와 대상 시스템 폴더 안으로 제한한다.
- `AX-Platform/platform/packages`는 플랫폼 팀 소유다. 직접 수정하지 않고 변경 필요사항을 제안 또는 백로그 항목으로 전달한다.
- 다른 시스템의 코드, DB 스키마, 계약을 연계 편의 목적으로 수정하지 않는다. 연계는 Approved API/Event 계약과 Mock을 사용한다.

### 비간섭 규칙

- `CLAUDE.md`, `.claude/`, `agents/*/CLAUDE.md`, `.agent-templates/`, `global/.claude/`, `init-agents.sh`는 Claude 소유 자산이다. 명시적 요청 없이 수정·복사·동기화하지 않는다.
- Codex 전용 하네스는 `AGENTS.md`, `.codex-templates/`, `init-codex.sh`, `codex-support/`에만 둔다.
- 사용자 홈의 `~/.claude`와 `~/.codex`를 프로젝트 초기화 과정에서 변경하지 않는다. 전역 설정은 현재 설치된 위치의 설정을 그대로 사용한다.
- 기존 변경과 실행 중인 작업을 먼저 확인하고, 소유자가 불명확한 변경은 건드리지 않는다.
- 새 저장소 생성, 원격 추가, push, 배포는 별도 지시가 있을 때만 수행한다.

### 착수 게이트

비사소한 작업은 다음 순서로 시작한다.

1. 루트 `CLAUDE.md`와 대상 프로젝트 `CLAUDE.md`를 읽는다.
2. `Project_document/05_통합개발계획서_Enterprise_Digital_Platform_v1.md`, `06_Platform_Standard_ADR_v1.md`, 최신 진행현황 문서를 확인한다.
3. 대상 `domains/<domain>/context.md`, `task-plan.md`, `checklist.md`, `context-notes.md`를 읽는다.
4. 계획이 없거나 설계 결정을 요구하면 코딩하지 않고 Planner 또는 책임자에게 이관한다.
5. 구현 후 프로젝트 관용 테스트·타입체크·빌드를 실행하고 결과를 기록한다.

설계 순서는 Business → Process → Domain → Data → Event → API → UI → Code를 유지한다.
