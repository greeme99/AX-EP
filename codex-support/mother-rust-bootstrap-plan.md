# Mother Rust 크레이트 착수 계획

AX-IMP, AX-AMP, AX-HRP를 승인된 EDP-SPEC-028 v1.1에 맞춰 독립 Axum 서비스로 준비한다. 첫 구현 단위는 세 크레이트 공통 기반이며, 각 서비스의 기동, 준비 상태 확인, 승인된 데이터 스키마와 인증 경계를 같은 방식으로 검증한다.

## 범위

- `AX-Platform/services/ax-imp`, `ax-amp`, `ax-hrp` Rust 크레이트를 생성한다.
- Axum, Tokio, SQLx, JWT 검증, CloudEvents 발행 설정을 승인 의존성 범위에서 구성한다.
- 포트 4110, 4120, 4130과 `/api/v1/*/health/ready` 준비 상태 API를 제공한다.
- 문서 28의 `imp`, `amp`, `hrp` 마이그레이션과 모듈별 최소 업무 API를 순차 구현한다.
- Keycloak 8081, PostgreSQL 15432, Event Archive 4050, ERP 연계를 P-B5 E2E로 검증한다.

## 경계

- `AX-Platform/platform/packages`와 Event Catalog는 플랫폼 팀 소유이며 직접 수정하지 않는다.
- 기존 Mother Portal UI는 이번 Rust 백엔드 착수 범위에서 수정하지 않는다.
- 시작 스크립트 변경과 실제 인프라 기동은 각 서비스 빌드·헬스체크가 확인된 뒤 별도 단계로 수행한다.
- AX-Platform에는 기존 Cargo 워크스페이스가 없으므로, 세 서비스는 독립 Cargo 크레이트로 유지한다.
- Event Archive는 미등록 CloudEvents 타입을 보관할 수 있지만, Event Catalog의 `imp`·`amp`·`hrp` 타입 등록은 Antigravity 승인 뒤의 별도 작업으로 둔다.

## 제안 구현 순서

1. 세 서비스의 독립 Cargo 크레이트, 공통 런타임 설정, 준비 상태 API를 만든다. 이 단계는 확정됐다.
2. 각 스키마 SQLx 마이그레이션을 넣고 로컬 PostgreSQL에서 적용을 검증한다.
3. Keycloak JWT 설정과 역할 가드 경계를 넣고 인증 없는 요청의 차단을 검증한다.
4. HRP의 Keycloak·AMP·ERP 실제 호출은 서비스 계정과 실패 보상 계약을 Antigravity가 확정한 뒤 구현한다.
5. Archive 실제 발행과 `hrp.*` Event Catalog 등록은 계약·소유권 승인 뒤 구현한다.
6. 확정된 I/F 범위에서 P-B5 Gate 1부터 Gate 4까지 관통 테스트와 런처 연계를 수행한다.

## 확인된 연동 기준

- PostgreSQL은 `127.0.0.1:15432/axedp`이며 `imp`, `amp`, `hrp` 스키마를 분리한다.
- JWT는 Keycloak issuer `http://localhost:8081/realms/ax-enterprise`와 JWKS를 사용한다. `sub`, `company_code`를 요구하고 콜론이 포함된 `roles`를 처리한다.
- Archive는 `POST /api/v1/internal/events/archive`로 CloudEvent `id`, `type`, `source`, `time`을 받고 `id` 멱등을 보장한다.

## 완료 기준

- 세 크레이트가 `cargo check`와 단위 테스트를 통과한다.
- 세 준비 상태 URL이 각 지정 포트에서 응답한다.
- DB와 JWT 경계 검증은 실제 서비스 경유로 실행한다.
- 이벤트 계약은 Antigravity 승인 계약 또는 Archive의 미등록 타입 수용 정책으로 검증 가능해야 한다.

## 구현 상태

- 2026-11-26에 세 독립 크레이트와 준비 상태 API, 환경 변수 예시, 스키마 생성 마이그레이션 골격을 생성했다.
- 2026-11-26에 로컬 `ax-postgres`의 `axedp` 데이터베이스에 IMP 4개, AMP 4개, HRP 6개 테이블 마이그레이션을 적용하고 검증했다.
- `cargo fmt --check`와 `cargo metadata --no-deps`는 세 크레이트에서 통과했다.
- Windows C++ Build Tools 설치 후 세 크레이트의 단위 테스트가 각각 1건씩 통과했다.
- EDP-SPEC-028 v1.2와 AX-EP-STD-001 v1.1에 맞춘 IMP·AMP·HRP OpenAPI 3.1 계약을 각 크레이트에 추가했다.

## 열린 질문

- HRP가 Keycloak, AMP, ERP를 호출할 때 사용할 서비스 계정과 실패 보상 계약은 Antigravity 계약 확정 뒤 추가한다.
- `hrp.*` CloudEvents 타입의 Event Catalog 등록은 플랫폼 소유권 승인 뒤 추가한다.
