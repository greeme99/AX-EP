# Codex Cross-functional TF 지원 하네스

이 폴더는 Claude 주도 Enterprise Digital Platform 프로젝트에 Codex가 비간섭 방식으로 참여하기 위한 운영 기록이다.

## 소유권 경계

- Claude 및 프로젝트 책임자 소유. 설계, 통합 기준선, `CLAUDE.md`, `.claude/`, Agent 템플릿.
- Platform Team 소유. `AX-Platform/platform/packages`, 공통 계약과 표준 패키지.
- Codex 지원 범위. 배정된 신규 시스템의 단위 과제, Codex용 `AGENTS.md`, 검증 증적과 지원 기록.

## 현재 우선 지원 대상

- AX-WMS. P2 Platform-Native, 실물 재고·로케이션·입출고 SSOT.
- AX-PLM. P3 독립 Core Domain, 제품·품목·EBOM·ECO 원천.
- AX-QMS. P3 검사기준·부적합·CAPA.
- AX-CRM. P3 영업기회·고객 접점·서비스 요청·클레임.
- AX-OMS. P1 수주·출하지시 SSOT.

## 공통 개발 표준 및 포트 기준선 (2026-11-27 확정)

- **최종 포트 기준 (EDP-SPEC-028 v1.2).** `AX-IMP` API `4110` (Web `3011`), `AX-AMP` API `4120` (Web `3012`), `AX-HRP` API `4130` (Web `3013`).
- **전달 가이드.** `codex-support/common-standards-handoff.md` (7대 UI·인증 공통 규칙, `ax-common.js` 연동 규약, AX-IMP 규칙집 관리 API 안내).
- **전사 표준 규칙집 원본.** `AX-Platform/platform/apps/all-in-one-portal/dev-standards.md` (`AX-EP-STD-001 v1.1`, 관리 주체 AX-IMP).
- **Mother 협업 규격서.** `Project_document/28_AX-EP_Mother_Module_Codex_Rust_개발협업가이드_v1.md` (`EDP-SPEC-028 v1.2`).

## 사용법

`./init-codex.sh <project_name> [domain_name]`을 실행한다. 대상 `AGENTS.md`가 이미 있으면 유지하며 Claude 파일이나 사용자 홈 전역 설정은 변경하지 않는다.
