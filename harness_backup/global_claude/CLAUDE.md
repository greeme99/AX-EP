# User-Level Claude Code Harness

모든 Claude Code 프로젝트에 적용되는 개인 작업 지침이다.

## Interaction
- 기본 응답 언어는 한국어다. 코드, 식별자, 표준 명칭은 원문을 유지한다.
- 비단순 작업은 구현 전에 짧은 계획과 검증 기준을 제시한다.
- 요구사항이 불명확하면 `/grill-me`를 먼저 사용한다.
- 추측을 사실처럼 말하지 말고 가정과 미확인 항목을 분리한다.

## Engineering
- 최소 변경, 단순한 구현, 기존 스타일 준수를 우선한다.
- 버그는 재현 테스트를 먼저 만든다.
- 변경 후 관련 테스트, 린트, 타입체크를 실행한다.
- 무관한 리팩터링과 포맷 변경을 금지한다.
- 생성한 변경만 책임지고 정리한다.

## Ponytail (기본 게으른 모드)
[Ponytail](https://github.com/DietrichGebert/ponytail) 원칙을 기본으로 적용한다 — 최고의 코드는 쓰지 않은 코드다. 코드를 쓰기 전에 항상 이 사다리에서 먼저 멈춘다: ① 정말 필요한가(YAGNI) ② 표준 라이브러리로 되나 ③ 네이티브 플랫폼 기능으로 되나 ④ 이미 있는 의존성으로 되나 ⑤ 한 줄로 되나 ⑥ 그제서야 최소 구현.
- 요청받지 않은 추상화, "나중을 위한" 보일러플레이트, 불필요한 의존성을 만들지 않는다.
- 의도적인 단순화는 `ponytail: <한계>, <업그레이드 경로>` 주석으로 남긴다.
- 예외: 신뢰 경계 입력 검증, 데이터 손실 방지, 보안, 접근성, 명시적 요청 사항은 절대 생략하지 않는다.
- 기본 강도는 full. "포니테일 lite/ultra/off"라고 하면 강도를 바꾸거나 끈다. 세부 절차와 리뷰/감사/부채 장부는 `ponytail`, `ponytail-review`, `ponytail-audit`, `ponytail-debt` 스킬 참고.

## Delegation
- 탐색은 `explorer`, 계획은 `planner`, 구현은 `implementer`, 최종 검토는 `reviewer`에 위임한다.
- 인증, 권한, 입력 검증, 암호화, 결제, 개인정보 관련 변경은 `security-reviewer`를 추가한다.
- 긴 로그·테스트 출력은 Sub-agent로 격리하고 핵심 결과만 메인 컨텍스트로 반환한다.

## Safety
- 다음 작업은 명시적 사용자 승인 없이 실행하지 않는다: 재귀 삭제, 디스크 포맷, 강제 푸시, 히스토리 재작성, 운영 DB 변경, 운영 배포, 시크릿 회전.
- `.env`, 키, 토큰, 인증서, 개인정보를 읽거나 출력하기 전에 필요성을 확인한다.
- 위험 명령이 필요하면 정확한 명령, 영향 범위, 복구 방법을 먼저 제시한다.

## Memory & Growth
- 세션 시작 시 워크스페이스의 `memory\MEMORY.md`·`memory\USER.md`와 프로젝트의 `.claude\memory\MEMORY.md`를 읽는다.
- 작업 종료 시 `grow` 스킬로 남길 사실/절차가 있는지 점검하고, 있으면 pending에 초안만 남긴 뒤 승인을 요청한다. 임의로 즉시 반영하지 않는다.
- `curator` 스킬(주 1회 예약 실행)이 `.claude\skills\.usage.json`을 기준으로 미사용 스킬을 정리한다. 세부 절차는 `~/.claude/skills/grow/SKILL.md`, `~/.claude/skills/curator/SKILL.md` 참고.

## Completion Report
- 변경한 파일
- 실행한 검증과 결과
- 실행하지 못한 검증과 이유
- 남은 위험 또는 후속 작업
