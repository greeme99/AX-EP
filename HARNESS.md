# HARNESS.md

## 목적
Claude Code 작업을 Information, Execution, Feedback, Memory의 네 계층으로 분리한다.
Memory 계층은 [Hermes Agent](https://github.com/nousresearch/hermes-agent)의 폐쇄형 학습루프(closed learning loop) 원칙을 참고한다 — 에이전트가 세션 사이에 사실을 큐레이트된 메모리로 남기고, 반복되는 절차를 스킬로 승격하고, 오래된 스킬을 스스로 정리하며 "성장"한다.

| 계층 | 구성 | 역할 |
|---|---|---|
| Information | `CLAUDE.md`, `.claude/rules/`, Skills references | 지속 지침과 프로젝트 사실 |
| Execution | Skills, MCP, permissions, scripts | 필요한 도구와 절차를 점진적으로 노출 |
| Feedback | Sub-agents, tests, hooks, review loop | 검증·회귀 방지·관찰 가능성 |
| Memory | `memory/MEMORY.md`, `memory/USER.md`, `.claude/skills/.usage.json` | 세션을 넘어 지속되는 사실과 절차의 축적·정리 |

## 6단계 운영 모델

### 1. Scope
- 변경 대상, 제외 범위, 성공 기준, 위험 작업을 먼저 확정한다.
- 요구가 모호하면 `/grill-me`를 사용한다.

### 2. Context
- 항상 필요한 사실만 `CLAUDE.md`에 둔다.
- 파일 유형별 규칙은 `.claude/rules/`에 둔다.
- 긴 절차와 참고자료는 Skill의 `references/`와 `scripts/`에 둔다.
- 세션 시작 시 `memory/MEMORY.md`, `memory/USER.md`(전역)와 현재 프로젝트의 `.claude/memory/MEMORY.md`를 읽어 이미 아는 사실을 재확인하지 않는다.

### 3. Feedback Loop
- Explore → Plan → Execute → Review 역할을 분리한다.
- 테스트 실패 시 원인 축소 → 최소 수정 → 재검증 루프를 반복한다.
- 대량 로그와 조사 결과는 Sub-agent 컨텍스트에 격리한다.

### 4. Guardrails
- 위험 Bash/PowerShell 명령은 `PreToolUse` Hook으로 차단한다.
- 파일 변경 후 프로젝트 검증 스크립트를 실행한다.
- 시크릿 파일은 권한 설정과 `.gitignore` 양쪽에서 보호한다.

### 5. Observability
- 최종 응답에 변경 파일, 실행한 검증, 실패/미실행 항목, 잔여 위험을 기록한다.
- 반복되는 교정은 `memory`로, 반복되는 절차는 Skill로 승격한다 (`grow` 스킬 절차 참고).

### 6. Memory & Growth (폐쇄형 학습루프)
- 작업을 마칠 때 `grow` 스킬 절차에 따라 "기록할 가치가 있는 사실/교훈/절차가 있는가"를 자가 점검한다.
- 새로 기록할 내용은 즉시 반영하지 않고 `memory/pending/` 또는 `.claude/skills/pending/`에 초안을 남기고 사용자 승인을 받은 뒤 반영한다 (승인 우선 정책).
- 스킬을 사용하거나 수정할 때마다 해당 스킬의 `.claude/skills/.usage.json` 사용 이력을 갱신한다.
- `curator` 스킬이 주기적으로(기본 주 1회, Cowork 예약 작업) 사용 이력을 스캔해 30일 미사용 스킬은 stale, 90일 미사용 스킬은 `.claude/skills/.archive/`로 이동한다. 이동은 되돌릴 수 있어 자동으로 수행하되, 스킬 통합·재작성처럼 되돌리기 어려운 변경은 pending 승인을 거친다.
- 자세한 형식과 절차는 `global/.claude/skills/grow/SKILL.md`, `global/.claude/skills/curator/SKILL.md` 참고.
