# Claude Workspace Harness (AX-EP)

```text
[ACTIVE_RULES_INDEX]
- Cost Engineering : [COST_ENGINEERING_RULES] (과다 compact 금지, 온디맨드 로딩, 4대 스킬)
- Architecture     : HARNESS.md (4계층) — 구조 변경·하네스 작업 시에만 Read
- Engineering      : Think Before Coding | Ponytail(Simplicity) | Surgical Changes | Goal-Driven | Safe Autonomy
- Collaboration    : 프로젝트별 CLAUDE.md 우선, Antigravity(AGENTS.md) 협업·비간섭 경계 유지
- On-Demand Skills : grill-me, ponytail, caveman, handoff, cost-engineering(수동 전용)
- Session Protocol : .claude/rules/session.md (세션·메모리 규칙)
```

## [COST_ENGINEERING_RULES] (강제)

- **출력(caveman)**: 인사·요약 반복·자명한 코드 해설 금지. Diff·검증 결과·잔여 위험만. 수정 안 한 파일 재출력 금지.
- **코드(ponytail)**: YAGNI → 표준 라이브러리 → 기존 의존성 → 최소 구현. 단 입력 검증·에러 처리·보안·정확성은 생략 금지.
- **명확화(grill-me)**: 스펙·스택이 모호하면 코드 작성 전 `/grill-me`(또는 `mattpocock-skills:grilling`)로 성공 기준 확정. 확정 전 구현 금지.
- **인계(handoff)**: 작업 단위 전환 또는 컨텍스트 70~80% 도달 시 `/handoff`로 `.claude/HANDOFF.md`에 핵심 상태만 인계 후 `/clear` 제안. 매 턴·세션 시작 시 compact 금지.
- **스킬 가드**: `goal` 스킬 DENY(다단계 대규모 초기 설계 + 사용자 명시 요청 시만 예외). `cost-engineering`은 수동 전용.
- **읽기**: 큰 파일은 Grep/부분 Read. 이미 읽은 지침·파일 재읽기 금지. `docs/`·`references/`·MCP 스키마는 필요 시에만.
- **교차 검증**: Antigravity(`AGENTS.md`, `.agents/skills`)와 규칙·스킬 일관성을 유지한다.

## Core Engineering Behavior

1. **Think Before Coding**: 가정·모호성·트레이드오프를 구현 전 명시하고, 복수 해석 시 임의 선택하지 않는다.
2. **Simplicity First (Ponytail)**: 전역 `~/.claude/CLAUDE.md` Ponytail 준수.
3. **Surgical Changes**: 요청과 직결된 파일·줄만 수정하고, 무관한 리팩터링·포맷 변경은 금지한다.
4. **Goal-Driven Execution**: 비단순 작업은 `목표→검증 / 구현→검증 / 리뷰→완료` 형식으로 시작하며, 버그는 재현 테스트부터 작성한다.
5. **Safe Autonomy**: 전역 Safety 준수 + DB 초기화도 승인 필수.
6. **Closed Learning Loop**: 자동 메모리만 사용(중복 재읽기 금지). 남길 교훈은 종료 시 제안만 하고 승인 후 반영한다.

## Default Workflow
1. 모호 시 `/grill-me` → 2. `explorer` 조사 → 3. `planner` 최소 계획 → 4. `implementer` 단위 구현·테스트 → 5. `reviewer`(+보안 시 `security-reviewer`) 검토 → 6. 테스트·린트·타입체크 결과 및 잔여 위험 요약 → 7. 필요 시 교훈 제안.

## Project Boundary
- 하위 프로젝트의 구체적 스택·명령·아키텍처는 해당 프로젝트 `CLAUDE.md`가 우선한다(안전 규칙 제외).
- 상세 절차·스펙은 `docs/` 또는 `.claude/skills/`로 분리해 온디맨드로 로드한다.
