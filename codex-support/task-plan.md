# Codex TF 온보딩 계획

1. 워크스페이스 구조와 기준문서를 조사한다. 검증은 Tier·로드맵·ADR·소유권 요약으로 확인한다.
2. Claude와 Codex 자산의 소유권 경계를 정의한다. 검증은 Claude 소유 파일 무변경으로 확인한다.
3. 비파괴 Codex 하네스와 프로젝트 지침을 구성한다. 검증은 반복 실행 시 기존 파일 유지로 확인한다.
4. 우선 지원 시스템에 지침을 초기화하고 다음 명령 대기 상태로 전환한다. 검증은 대상별 `AGENTS.md` 존재로 확인한다.
5. [Doc 28 v1.2 & AX-EP-STD-001 v1.1] AX-EP Mother 3대 모듈(AX-IMP/AX-AMP/AX-HRP) Rust 구현.
   - 기준 문서: `codex-support/common-standards-handoff.md` 및 `AX-Platform/platform/apps/all-in-one-portal/dev-standards.md`.
   - AX-IMP: Axum 기반 포트 4110 REST API, I/F 허브 파이프라인 관제 및 개발 표준 규칙집 관리 API(`GET/PUT /api/v1/imp/standards`) 구현.
   - AX-AMP: Axum 기반 포트 4120 REST API 및 RBAC/결재선/라이선스 관리 구현.
   - AX-HRP: Axum 기반 포트 4130 REST API 및 임직원 마스터(SSOT)/조직도/근태/급여/평가 관리 구현.
   - UI 공통 규약: `ax-common.js` 훅(`data-ax-current-menu`, `window.AX_USER`, `window.AX_LOGOUT`, `aria-current="page"`) 및 7대 공통 규칙 준수.
   - PostgreSQL 15432 `imp`, `amp`, `hrp` 스키마 마이그레이션 적용.
   - Keycloak 8081 OIDC JWT 검증 미들웨어 탑재(`openid email profile ax-claims` 기반 단일 계정).
   - P-B5 무우회 4단계 E2E 관통 테스트 수행.
