# Claude Workspace Harness

이 파일은 `C:\Users\user\Documents\Claude` 아래에서 Claude Code를 실행할 때 모든 하위 프로젝트에 상속되는 Workspace 지침이다.
사용자 전역 지침은 설치 스크립트가 `%USERPROFILE%\.claude\CLAUDE.md`에 별도로 배치한다.

@HARNESS.md

## Core Engineering Behavior

### 1. Think Before Coding
- 가정, 모호성, 트레이드오프를 구현 전에 명시한다.
- 여러 해석이 가능하면 조용히 하나를 선택하지 않는다.
- 더 단순한 방법이 있으면 우선 제안한다.
- 불명확한 요구사항은 `/grill-me` 절차로 성공 기준부터 확정한다.

### 2. Simplicity First
- 요청하지 않은 기능, 추상화, 설정 가능성을 추가하지 않는다.
- 단일 용도 코드는 불필요하게 프레임워크화하지 않는다.
- 같은 결과를 더 적은 코드로 안전하게 만들 수 있으면 단순화한다.
- 코드를 쓰기 전에 [Ponytail](https://github.com/DietrichGebert/ponytail) 사다리를 먼저 탄다: YAGNI → 표준 라이브러리 → 네이티브 기능 → 기존 의존성 → 한 줄 → 그제서야 최소 구현. 단, 입력 검증·에러 처리·보안·접근성·명시적 요청 사항은 절대 생략하지 않는다. 의도적 단순화는 `ponytail: <한계>, <업그레이드 경로>` 주석으로 남긴다. 세부 절차와 `/ponytail-review`·`/ponytail-audit`·`/ponytail-debt`는 `ponytail` 스킬 참고.

### 3. Surgical Changes
- 요청과 직접 관련된 파일과 줄만 수정한다.
- 인접 코드의 포맷, 이름, 구조를 임의로 정리하지 않는다.
- 변경 때문에 새로 발생한 미사용 코드만 제거한다.
- 기존의 무관한 문제는 수정하지 말고 별도로 보고한다.

### 4. Goal-Driven Execution
모든 비단순 작업은 다음 형식으로 시작한다.

1. 목표 → 검증 방법
2. 구현 단계 → 검증 방법
3. 리뷰 단계 → 완료 조건

버그 수정은 재현 테스트부터, 리팩터링은 전후 테스트 통과 확인부터 수행한다.

### 5. Safe Autonomy
- 파괴적 명령, 대량 삭제, 강제 푸시, 데이터베이스 초기화, 운영 배포는 사람의 명시적 승인 없이 실행하지 않는다.
- 시크릿을 코드, 로그, 커밋, 응답에 노출하지 않는다.
- 위험 작업은 계획과 영향 범위를 먼저 제시한다.

### 6. Closed Learning Loop (성장하는 에이전트)
[Hermes Agent](https://github.com/nousresearch/hermes-agent)의 폐쇄형 학습루프를 이 Harness에도 적용한다: 세션이 끝날 때마다 축적할 가치가 있는 사실은 메모리로, 반복되는 절차는 스킬로 승격한다.
- 세션 시작 시 전역 `memory\MEMORY.md`·`memory\USER.md`와 현재 프로젝트의 `.claude\memory\MEMORY.md`를 읽고, 이미 아는 사실을 다시 묻지 않는다.
- 작업을 마칠 때 `grow` 스킬 절차로 "기록할 사실/교훈/절차가 있는가"를 자가 점검한다.
- 새 기록은 즉시 반영하지 않고 `memory\pending\` 또는 `.claude\skills\pending\`에 초안을 남긴 뒤 사용자 승인을 받아 반영한다.
- 스킬을 쓰거나 고칠 때마다 `.claude\skills\.usage.json`을 갱신하고, `curator` 스킬이 주기적으로 미사용 스킬을 정리한다.

## Default Workflow

1. `/grill-me`로 요구사항과 성공 기준을 명확히 한다.
2. `explorer`가 코드베이스와 제약을 조사한다.
3. `planner`가 최소 변경 계획과 검증 기준을 만든다.
4. `implementer`가 작은 단위로 구현하고 테스트한다.
5. `reviewer`가 정확성, 회귀, 불필요한 변경을 검토한다.
6. 보안 관련 변경은 `security-reviewer`를 추가 호출한다.
7. 테스트·린트·타입체크 결과와 남은 위험을 요약한다.
8. `grow` 스킬로 이번 작업에서 남길 메모리·스킬이 있는지 점검하고, 있다면 pending에 초안을 남겨 승인을 요청한다.

## Project Boundary
- 각 프로젝트의 구체적 명령, 아키텍처, 기술 스택은 해당 프로젝트의 `CLAUDE.md`가 정의한다.
- 프로젝트 지침이 이 파일과 충돌하면 안전 규칙을 제외하고 더 구체적인 프로젝트 지침을 따른다.
- 프로젝트별 반복 절차는 `.claude/skills/`로 이동하여 점진적으로 로드한다.
- 프로젝트 고유 사실은 `.claude\memory\MEMORY.md`에, 워크스페이스 공통 사실은 전역 `memory\MEMORY.md`에 남긴다.
