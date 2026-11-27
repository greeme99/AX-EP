# HARNESS.md

## 4계층 아키텍처
| 계층 | 구성 | 역할 |
|---|---|---|
| Information | `CLAUDE.md`, `.claude/rules/`, `docs/` | 지속 지침과 온디맨드 프로젝트 사실 |
| Execution | Skills, MCP, `settings.json`, scripts | 필요한 도구·절차만 점진적(온디맨드) 노출 |
| Feedback | Sub-agents, tests, hooks, review loop | 검증·회귀 방지·대량 로그 격리 |
| Memory | `ai-memory`, `memory/MEMORY.md`, `.usage.json` | 세션을 넘는 핵심 사실·절차 축적 |

## 운영 원칙 (6단계)
1. **Scope**: 변경 범위·제외 범위·성공 기준·위험 작업을 먼저 확정한다(모호 시 `/grill-me`).
2. **Context**: 상시 필수 사실만 `CLAUDE.md`에 두고, 파일별 규칙은 `.claude/rules/`, 긴 절차·스펙은 `docs/`·스킬 `references/`로 분리해 온디맨드 로드한다.
3. **Feedback Loop**: Explore → Plan → Execute → Review 역할을 분리하고, 긴 로그·조사는 Sub-agent에 격리한다.
4. **Guardrails**: 위험 명령은 `PreToolUse` Hook으로 차단하고, 시크릿은 `permissions.deny`와 `.gitignore`로 이중 보호한다.
5. **Observability**: 최종 응답에 변경 파일, 실행 검증, 미실행 항목, 잔여 위험만 간결히 보고한다.
6. **Memory & Growth**: 새 메모리·스킬은 `pending/`에 초안을 남겨 사용자 승인 후 반영한다. 미사용 스킬 정리는 `curator` 정책(30일 stale, 90일 `.archive/`/`.disabled/` 이동, 삭제 금지)을 따른다.
