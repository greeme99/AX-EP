# Claude Workspace Harness (AX-EP)

```text
[ACTIVE_RULES_INDEX]
- Cost Engineering : [COST_ENGINEERING_RULES] (과다 compact 금지, 온디맨드 로딩, 4대 스킬)
- Architecture     : @HARNESS.md (4계층: Information / Execution / Feedback / Memory)
- Engineering      : Think Before Coding | Ponytail(Simplicity) | Surgical Changes | Goal-Driven | Safe Autonomy
- Collaboration    : 프로젝트별 CLAUDE.md 우선, Antigravity(AGENTS.md) 협업·비간섭 경계 유지
- On-Demand Skills : grill-me, ponytail, caveman, handoff(ai-memory-handoff), cost-engineering(수동 전용)
```

@HARNESS.md

## [COST_ENGINEERING_RULES] (강제)

- **최소 코드 + 최소 서술**: 응답·코드 생성 시 `ponytail`(과설계 배제) + `caveman`(불필요 서술 배제, Diff·검증 위주) 원칙을 기본 적용한다. 단, 입력 검증·에러 처리·보안·정확성은 절대 생략하지 않는다.
- **선행 명확화**: 스펙이 모호하면 코드 작성 전 `grill-me`로 성공 기준을 확정한다.
- **세션 인계**: 세션 전환·컨텍스트 임계 시 `handoff` / `ai-memory-handoff`로 핵심 상태만 인계한다.
- **과다 압축·재읽기 금지**: `/compact`나 메모리 압축을 매 턴·세션 시작 시 자동 실행하지 않는다. 사용자가 요청하거나 컨텍스트가 실제로 70~80%에 도달했을 때만 제안한다. 이미 로드된 지침을 매 턴 다시 읽지 않는다.
- **온디맨드 로딩**: 스킬 본문, MCP 스키마, 상세 문서(`docs/`, `references/`)는 필요할 때만 로드한다.
- **스킬 가드**: `goal` 스킬은 다단계 대규모 설계 초기 외에는 DENY. `cost-engineering` 스킬은 사용자 명시적 호출 시에만 실행한다.
- **교차 검증**: Antigravity(`AGENTS.md`, `.agents/skills`)와 규칙·스킬 일관성을 유지한다.

## Core Engineering Behavior

1. **Think Before Coding**: 가정·모호성·트레이드오프를 구현 전 명시하고, 복수 해석 시 임의 선택하지 않는다.
2. **Simplicity First (Ponytail)**: YAGNI → 표준 라이브러리 → 네이티브 기능 → 기존 의존성 → 한 줄 → 최소 구현 순으로 단순화한다. 의도적 단순화는 `ponytail: <한계>, <업그레이드 경로>` 주석으로 남긴다.
3. **Surgical Changes**: 요청과 직결된 파일·줄만 수정하고, 무관한 리팩터링·포맷 변경은 금지한다.
4. **Goal-Driven Execution**: 비단순 작업은 `목표→검증 / 구현→검증 / 리뷰→완료` 형식으로 시작하며, 버그는 재현 테스트부터 작성한다.
5. **Safe Autonomy**: 파괴적 명령, 강제 푸시, DB 초기화, 운영 배포는 명시적 승인 없이 금지하며 시크릿을 노출하지 않는다.
6. **Closed Learning Loop**: 세션 시작 시 `ai-memory` 또는 프로젝트 `.claude/memory/MEMORY.md`의 핵심만 참조(중복 재읽기 금지). 작업 종료 시 남길 교훈·절차가 있으면 `grow` 절차로 `pending/`에 초안을 남겨 승인을 요청한다.

## Default Workflow
1. 모호 시 `/grill-me` → 2. `explorer` 조사 → 3. `planner` 최소 계획 → 4. `implementer` 단위 구현·테스트 → 5. `reviewer`(+보안 시 `security-reviewer`) 검토 → 6. 테스트·린트·타입체크 결과 및 잔여 위험 요약 → 7. 필요 시 `grow`로 pending 초안 제안.

## Project Boundary
- 하위 프로젝트의 구체적 스택·명령·아키텍처는 해당 프로젝트 `CLAUDE.md`가 우선한다(안전 규칙 제외).
- 상세 절차·스펙은 `docs/` 또는 `.claude/skills/`로 분리해 온디맨드로 로드한다.
