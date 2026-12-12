# Session & Memory Protocol
- `/clear`: 모듈 또는 작업 단위가 바뀔 때마다(비용 0). 이어갈 작업이면 `/handoff` 먼저.
- `/compact`: 70~80%에서만, 항상 focus 지정 (예: `/compact CRM quote API 변경과 테스트 결과만 유지`).
- `/context`: 긴 작업 중 주기 확인. 스킬·MCP 상주량이 크면 `/mcp`로 끈다.
- 서브에이전트: 탐색(Explore/explorer, haiku 권장)·테스트/빌드 로그·웹 조사는 위임하고 요약만 받는다. 단일 파일 수정은 위임 금지(콜드스타트 비용).
- 모듈 작업: 해당 모듈 폴더에서 세션 시작 → 하위 CLAUDE.md만 자동 로드. 루트에서 전 모듈 탐색 금지.
- 메모리: 자동 메모리 1주제 1파일, 코드·git으로 알 수 있는 것은 저장 금지. `.claude/HANDOFF.md`는 최신 1건만 유지(누적 금지).
