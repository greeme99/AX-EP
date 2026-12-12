---
name: cost-engineering
disable-model-invocation: true
description: >
  Claude Code와 Antigravity(AGENTS.md / .agents/skills) 양쪽 환경의 토큰 비용을 동일 품질 조건 하에서 최소화한다.
  과다 compact와 매 턴 전체 지침 재읽기를 금지하고, grill-me / Ponytail / Caveman / Handoff 중심으로 지침을 재정비한다.
  트리거: /cost-engineering, 토큰 최적화, cost engineering, 스킬 정리, Antigravity 검증, agy로 스킬 세팅.
  절대 매 턴 자동 실행하지 않는다. 사용자가 명시적으로 호출할 때만 동작한다.
---

# Cost Engineering for Claude Code + Antigravity (v2.1)

## 핵심 원칙 (절대 위반 금지)

1. **과다 압축 금지**
   `/compact` 또는 MEMORY/CLAUDE.md 자동 압축을 매 턴·세션 시작 시 실행하지 않는다.
   압축은 사용자가 요청하거나 컨텍스트가 실제로 70~80%에 도달했을 때만 제안한다.

2. **온디맨드 로딩 (재읽기 금지)**
   Skills body, MCP 스키마, 상세 문서(`docs/`, `references/`)는 호출될 때만 로드한다.
   이미 컨텍스트에 로드된 지침을 매 턴 다시 읽지 않는다.

3. **승인 게이트**
   파일 수정, 스킬 설치/OFF, settings 변경, Antigravity CLI(`agy`) 실행은 **반드시 사용자 승인 후** 진행한다.

4. **필수 4대 스킬 중심**
   - `grill-me` (스펙 모호 시 선행)
   - `ponytail` (불필요 코드·과설계 최소화)
   - `caveman` (불필요 서술 제거, Diff·핵심 위주)
   - `handoff` / `ai-memory-handoff` (세션 전환 시 핵심 상태만 인계)
   위 4개만 기본 권장. 나머지는 프로젝트 필요에 따라 On/Off(삭제 금지, `.disabled` 격리).

5. **협업 원칙 보존 & 교차 검증**
   Claude Code(`CLAUDE.md`, `.claude/`)와 Antigravity(`AGENTS.md`, `.agents/`) 간 협업 경계·권한 우선순위·비간섭 규칙·보안 `deny` 규칙은 절대 훼손하지 않는다.
   가능하면 `agy` CLI 또는 양쪽 설정 직접 비교로 일관성을 교차 검증한다.

## 실행 절차

### Phase 0: 트리거 확인
- 사용자가 `/cost-engineering` 또는 명시적 최적화/검증 요청을 했는가?
- 아니면 즉시 종료하고 "필요하면 /cost-engineering 호출하세요"라고만 답한다.

### Phase 1: 진단 (읽기 전용)
- Claude Code 측: `./CLAUDE.md`, `./HARNESS.md`, `./.claude/settings.json`, `./.claude/rules/`, `./.claude/hooks/`, `./.claude/skills/`, `~/.claude/CLAUDE.md`, `~/.claude/settings.json`, `~/.claude/skills/`
- Antigravity 측: `./AGENTS.md`, `./.agents/skills/`, `~/.gemini/GEMINI.md`, `~/.gemini/config/skills/`, `~/.gemini/config/mcp_config.json`
- 진단 항목 D1~D9(파일 크기, 상단 인덱스, 중복, 메모리, `allow`, `rules paths`, `hooks`, 스킬/MCP 폭발, 양쪽 일관성)를 표로 정리한다.

### Phase 2: Antigravity 교차 검증 (가능한 경우)
- `agy --help`, `agy skills list`, `agy status` 실행 가능 시 교차 확인한다.
- `agy` 미설치 시 "Antigravity CLI 미설치 (IDE 내장 실행)"으로 기록하고 양쪽 파일 직접 비교로 진행한다.

### Phase 3: 제안서 출력 및 승인 요청
- D1~D9 표, 실행 항목 체크리스트, 변경하지 않는 항목(보안 deny·협업 원칙·핵심 ADR)을 제시하고 사용자 승인을 기다린다.

### Phase 4: 승인 후 실행
1. 백업: 대상 파일을 `.cost-eng-backups/<YYYYMMDDHHmm>/`에 백업한다.
2. 패치: 상단 `[ACTIVE_RULES_INDEX]` 및 `[COST_ENGINEERING_RULES]` 반영, 중복 제거.
3. 스킬 On/Off: 미사용·중복 스킬은 삭제하지 않고 `.disabled` 폴더로 이동한다.
4. 검증 보고: 파일별 Before/After 줄 수·바이트 절감표와 양쪽 일관성 검증 결과를 보고한다. 커밋은 사용자에게 맡긴다.
