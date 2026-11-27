# Codex TF 온보딩 컨텍스트 노트

## 2026-07-18

- Claude가 설계·통합의 주 책임자이고 Codex는 Cross-functional TF 지원 역할로 한정한다.
- P0는 완료·Baselined 상태이며 P1은 런타임 게이트와 ERP Core·OMS 본개발이 남아 있다.
- 신규 Platform-Native 대상은 AX-WMS, AX-PLM, AX-QMS, AX-CRM, AX-OMS다.
- 기존 `init-agents.sh`는 Claude 하네스용이며 `$HOME/.claude` 병합 동작이 있어 Codex 온보딩에는 실행하지 않는다.
- Codex 하네스는 별도 `init-codex.sh`와 `AGENTS.md`만 사용하고 사용자 홈 전역 설정을 복제하지 않는다.
- 공통 패키지는 Platform Team 소유이므로 도메인 과제에서 직접 수정하지 않는다.
- `init-codex.sh`의 Bash 구문 검사와 실행 권한을 확인했다.
- AX-WMS, AX-CRM, AX-PLM, AX-QMS, AX-OMS에 프로젝트별 `AGENTS.md`를 생성했다.
- 초기화를 두 번 실행해 두 번째 실행이 기존 파일을 모두 유지함을 확인했다.
- 초기화 전후 Claude 소유 `CLAUDE.md`와 `init-agents.sh`의 SHA-256 체크섬이 동일함을 확인했다.
- 경로 이탈 입력 `../escape`가 상태 1로 거부되고 외부 파일이 생성되지 않음을 확인했다.

## 2026-11-26 (AX-EP Mother 모듈 Rust 협업 착수 및 AX-HRP 확장)

- Antigravity가 Mother 모듈(AX-EP) 표준화 및 AX-IMP/AX-AMP/AX-HRP 규격서(`Project_document/28_AX-EP_Mother_Module_Codex_Rust_개발협업가이드_v1.md`) v1.1을 작성했다.
- Codex는 Rust(Axum + SQLx + Tokio) 기반으로 AX-IMP(4110), AX-AMP(4120), AX-HRP(4130)의 3대 서비스를 구현한다.
- Keycloak OIDC(8081), PostgreSQL(15432, imp/amp/hrp 스키마), Archive(4050), AX-ERP(8000)와의 I/F 무결성을 검증하고 P-B5 무우회 관통 원칙을 준수한다.
