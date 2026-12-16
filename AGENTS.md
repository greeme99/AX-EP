# AGENTS.md (전역 — Antigravity / Codex)

```text
[ACTIVE_RULES_INDEX]
- Cost Engineering : [COST_ENGINEERING_RULES] (과다 compact 금지, 온디맨드 로딩, 4대 스킬)
- Coding 10 Rules  : 사고→단순성→외과적변경→목표검증→끝콜론금지→한글헤더→Plan/Checklist→테스트→시맨틱커밋→에러읽기
- Platform Vision  : Enterprise Digital OS (Business→Process→Domain→Data→Event→API→UI→Code)
- Master/DB Std    : AX-EP-STD-001 v1.7 (ADR-026~027, STD-ARC-01·10~13: Next.js/Rust 기준, PG 단일화, SSOT·4대 불변식)
- Collab Boundary  : 권한 우선순위(1~4) | 지원범위(AX-WMS/CRM/PLM/QMS/OMS) | 비간섭 규칙 | 착수 게이트
```

LLM 코딩 실수 방지 및 멀티에이전트 협업 기준선. 속도보다 신중함을 우선하며 사소한 작업엔 판단으로 완화한다.

## [COST_ENGINEERING_RULES] (강제)
- **최소 코드 + 최소 서술.** 응답·코드 생성 시 `ponytail`(과설계 배제) + `caveman`(불필요 서술 배제, Diff·검증 위주) 원칙을 적용한다. 단, 입력 검증·에러 처리·보안·정확성은 절대 생략하지 않는다.
- **선행 명확화.** 스펙이 모호하면 코드 작성 전 `grill-me` 절차로 성공 기준을 확정한다.
- **세션 인계.** 세션 전환·컨텍스트 임계 시 `handoff` / `ai-memory-handoff`로 핵심 상태만 인계한다.
- **과다 압축·재읽기 금지.** `/compact`나 메모리 자동 압축을 매 턴·세션 시작 시 실행하지 않는다. 사용자가 요청하거나 컨텍스트가 실제로 70~80%에 도달했을 때만 제안한다. 이미 로드된 지침을 매 턴 다시 읽지 않는다.
- **온디맨드 로딩.** 스킬 본문, MCP 스키마, 상세 문서(`Project_document/`, `docs/`)는 필요할 때만 로드한다.
- **스킬 가드.** `goal` 스킬은 다단계 대규모 설계 초기 외에는 DENY. `cost-engineering` 스킬은 사용자 명시적 호출 시에만 실행한다.

## 코딩 실수 방지 10조
1. **코딩 전 사고.** 가정·트레이드오프를 명시하고 불확실하면 질문한다. 복수 해석 시 임의 선택 금지, 더 단순한 대안이 있으면 제시한다.
2. **단순성 우선 (Ponytail).** 요구 이상 기능·추상화·유연성·불가능한 에러 처리를 금지한다. 200줄이 50줄로 가능하면 단순화한다.
3. **외과적 변경.** 요청과 직결된 곳만 수정한다. 인접 코드/주석/포맷 개선·무관 dead code 삭제 금지, 자기 변경이 만든 orphan만 제거한다.
4. **목표 기반 실행.** 성공 기준(재현 테스트·전후 테스트 통과) 정의 후 검증될 때까지 반복한다. 다단계 작업은 `단계 → 검증` 계획을 명시한다.
5. **한국어 문장 끝 콜론 금지.** 한국어 문장 끝에는 마침표/물음표/느낌표만 사용한다(다음 줄이 리스트/예시여도 `:` 금지, 코드·키-값·라벨 내부만 허용).
6. **파일 헤더 한글 주석.** 새 소스 파일 첫 줄(필수 지시자 바로 아래)에 역할을 한 줄 한국어 주석으로 적는다(설정 파일 제외).
7. **Plan + Checklist + Context Notes.** 비사소한 작업 전 Plan, `checklist.md`, `context-notes.md`를 준비한다. 계획만 받고 코딩 요청 시 먼저 생성 여부를 확인한다.
8. **완료 표시 전 테스트 실행.** 코드 변경 후 반드시 테스트(미구축 시 빌드/컴파일)를 선제 실행해 결과를 보고한다.
9. **시맨틱 커밋.** 한 문장으로 설명 가능한 논리 단위 완료 시 커밋한다(프로토타입·별도 지시 시 예외).
10. **에러는 읽고 추측 금지.** 전체 에러·스택 트레이스·실제 로그를 확인해 원인을 확정한 뒤 수정한다.

## Enterprise Digital Platform 기준선 (Claude CoWork Imported)
> "우리는 ERP를 구축하는 것이 아니라, Enterprise Digital Operating System을 구축한다."

- **Vision & Objectives.** 전자제조기업 전 핵심 업무를 통합하는 AI 기반 Digital Operating System. E2E Value Chain Integration, SSOT, BPR, DX, AX, Real-time Decision, Data-Driven Management.
- **Business Models.** OBM, OEM, ODM, Component & Module, Semi-finished Product.
- **Value Chain.** Market Intelligence → Sales & Marketing → PLM → R&D → NPI → Integrated Planning(Demand/S&OP/MPS/MRP/Capacity/Daily Schedule) → Purchasing & SCM → MES → Quality → Warehouse & Logistics → CRM/CS → Finance → EIS/BI → AI Decision Intelligence.
- **Core Domains (13).** Sales & Marketing, **PLM(독립 Core Domain)**, R&D, NPI, Planning, SCM, MES, Quality, Warehouse & Logistics, CRM, Finance, EIS/BI, AI Platform.
- **Architecture 순서.** 항상 `Business → Process → Domain → Data → Event → API → UI → Code` 순으로 설계한다(기술보다 Business 우선).
- **Development Principles.** Business First, Process First, Platform First, API First, Event First, AI First, Security by Design, Configuration over Coding, Simple is Better.
- **역할 분담.**
  - **Claude CoWork.** Enterprise/Solution/AI Architect, Business/Manufacturing Consultant, Project Reviewer(업무·아키텍처 선행 설계).
  - **Claude Code.** CoWork가 정의한 Business·Domain·Data·API·Architecture 기준 구현(임의 이탈 금지).
- **Success Criteria.** One Platform, One Process, One Data, End-to-End Integration, AI Ready, Real-time Enterprise, Scalable Architecture.

## Codex / Antigravity Cross-functional TF 운영 경계
Codex/Antigravity는 Claude가 주도하는 통합 프로젝트의 지원 멤버다. Claude와 프로젝트 책임자가 확정한 설계·계획·ADR을 구현 기준선으로 삼고 독자적 아키텍처 변경이나 범위 확장을 하지 않는다.

### 권한 우선순위
1. 사용자의 현재 지시와 승인된 프로젝트 의사결정.
2. `Project_document/06_Platform_Standard_ADR_v1.md`의 Approved/Baselined ADR.
3. 워크스페이스 및 대상 프로젝트의 `CLAUDE.md`, 도메인 `context.md`, `task-plan.md`.
4. 이 `AGENTS.md`와 전역 지침.

서로 충돌하거나 기준선이 불명확하면 구현을 중단하고 차이를 보고한다.

### 기본 지원 범위
- 우선 지원 대상은 Platform-Native 시스템(AX-WMS, AX-CRM, AX-PLM, AX-QMS, AX-OMS)이다.
- 작업은 사용자 또는 Claude가 배정한 단위 과제와 대상 시스템 폴더 안으로 제한한다.
- `AX-Platform/platform/packages`는 플랫폼 팀 소유다. 직접 수정하지 않고 제안/백로그로 전달한다.
- 다른 시스템의 코드·DB 스키마·계약은 연계 편의 목적으로 수정하지 않으며 Approved API/Event 계약과 Mock을 사용한다.

### 비간섭 규칙
- `CLAUDE.md`, `.claude/`, `agents/*/CLAUDE.md`, `.agent-templates/`, `global/.claude/`, `init-agents.sh`는 Claude 소유 자산이다. 명시적 요청 없이 수정·복사·동기화하지 않는다.
- Codex 전용 하네스는 `AGENTS.md`, `.codex-templates/`, `init-codex.sh`, `codex-support/`에만 둔다.
- 사용자 홈의 `~/.claude`와 `~/.codex`를 프로젝트 초기화 과정에서 임의로 변경하지 않는다.
- 소유자가 불명확한 기존 변경은 건드리지 않으며, 새 저장소 생성·원격 추가·push·배포는 별도 지시 시에만 수행한다.

### 착수 게이트
비사소한 작업은 다음 순서로 시작한다(이미 컨텍스트에 있는 문서는 중복 재읽기 생략).
1. 루트 `CLAUDE.md`와 대상 프로젝트 `CLAUDE.md`를 확인한다.
2. `Project_document/05_통합개발계획서_Enterprise_Digital_Platform_v1.md`, `06_Platform_Standard_ADR_v1.md`, 최신 진행현황 문서를 필요 시 참조한다.
3. 대상 `domains/<domain>/context.md`, `task-plan.md`, `checklist.md`, `context-notes.md`를 확인한다.
4. 계획이 없거나 설계 결정이 필요하면 코딩하지 않고 Planner 또는 책임자에게 이관한다.
5. 구현 후 프로젝트 관용 테스트·타입체크·빌드를 실행하고 결과를 기록한다.
