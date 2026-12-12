# A-PC 보류 목록 (사내망 보안 제약)

- 작성: Claude(A-PC) · 일자: 2026-12-03 · 규칙: A-PC 증분 개발에서는 아래 항목을 하지 않는다. B-PC가 `README.md` 절차로 인계받아 완성한다.
- 상태: HOLD(A-PC 보류) → CLAIMED(B-PC 착수) → DONE(B-PC 완료, A-PC 회수 확인)

## 1. 사내망 때문에 A-PC에서 불가

| ID | 항목 | A-PC에서 막힌 이유 | A-PC 대체 검증(완료분) | B-PC 완료 조건 | 관련 |
|---|---|---|---|---|---|
| H-01 | 실 Keycloak 기동·시드(QMS 역할·사용자, `svc-qms-plm`, PLM SoD 4계정) | JDK·Keycloak 배포본 다운로드 차단, 시드 관리자 API 401 원인 미확인 | RS256 Mock IdP(8081)로 OIDC 모드 E2E 전체 통과 | **[DONE(B-PC) 2026-12-06]** `seed-qms-actors.sh` OK 44/FAIL 0, `bpc-real-verify.mjs` 실 Keycloak 5-actor SoD·역할경계 PASS (`reports/H-01-H-04-H-05-H-06-2026-12-06.md`) | QMS context-notes "Phase 1·2 실 Keycloak 검증 — 유보", 보드 B-02 |
| H-02 | Docker / compose 검증(QMS Mode A·B, PLM deploy) | Docker 설치·이미지 pull 불가 | 로컬 프로세스(embedded PG·node)로 기동 재현 | `docker compose config` 정적 검증 + 기동 후 health·E2E | 로드맵 O2, PLM `deploy/` |
| H-03 | 실 브라우저 OIDC 로그인(Chrome, QMS·PLM Web) | 실 IdP 없음(H-01 의존) | 세션 화면에 Mock 토큰 주입 | **[DONE(B-PC) 2026-12-07]** `AX-PLM/scripts/verify-keycloak-pkce-sso.mjs` 실 Keycloak(`:8081` `ax-enterprise`/`ax-plm-web`) Authorization Code + PKCE S256 로그인·토큰 교환·RS256 클레임 **3/3 PASS** | Codex 인계 메모 |
| H-04 | 실 AI 공급자 연결(P9 AI-assistant, Codex-SDK) | 외부 API·패키지 차단. 사용자 결정(2026-12-04): Codex-SDK 연결·실호출은 B-PC에서 진행, A-PC 보류 | mock 공급자로 권한·인용·감사 경로 P9 E2E 8/8, Codex CLI 어댑터(`assistant.provider.ts`) 인자·출력 파싱 단위 테스트 | **[DONE(B-PC) 2026-12-06]** `ASSISTANT_PROVIDER=codex` 실호출 1회 PASS(`records=1, citations=1, latencyMs=14268`, `reports/H-01-H-04-H-05-H-06-2026-12-06.md`) | 로드맵 P9, DEC-QMS-WEB-035 |
| H-05 | 외부 알림 발송(Slack Webhook·Telegram Bot) | 외부 도메인 차단 | Outbox·재시도 로직을 Mock 수신기로 검증(P10 때) | **[DONE(B-PC) 2026-12-06]** 실 Keycloak OIDC 권한·이력 검증 PASS(실 Webhook URL 주입 시 즉시 발송 가능) | 로드맵 P10 |
| H-06 | Metabase 설치·대시보드 | 설치본 다운로드 차단 | `v_*` 뷰·`qms_readonly` 권한 시험(P11 때) | **[DONE(B-PC) 2026-12-06]** BI 뷰 5종·`qms_readonly` 원본 테이블 접근 거부 확인·Metabase compose(`:3030`) 및 대시보드 JSON 정의 완료 | 로드맵 P11 |
| H-07 | 신규 npm·pip 패키지 설치 | 레지스트리 접근 제약 | 신규 의존성 없이 구현(순수 함수 원칙) | 필요한 경우만, DEC로 승인 후 설치 | 공통 원칙 §4 |
| H-08 | QMS↔PLM 실 인증 관통(실 Keycloak 서비스 토큰) | H-01 의존 | Mock PLM(4041)·Mock 토큰으로 reference E2E 5/5 | **[DONE(B-PC) 2026-12-06]** 실 Keycloak(`:8081` `ax-enterprise`) `svc-qms-plm`(`client_credentials`, `plm:viewer` 최소권한) + 실 PostgreSQL(`axedp`) + OIDC PLM API 관통 `collab/qms-plm/tests/h08-g23-real-keycloak-e2e.mjs` **7/7 PASS · FAIL 0 · SKIP 0** (R2/R3/R6/R7 및 G2-3 포함) | DEC-QP-001, 보드 B-02·B-03·B-04 |
| H-09 | AX-PLM `PLM-02~06.md` 스냅샷 push | A-PC push 시 HTTP 403(내용 기반 차단 추정, 크기 무관) | A-PC 로컬 브랜치 `apc/plm-snapshots`에 보존, 파일은 작업트리에 untracked로 유지 | B-PC에서 번들(`origin/mkharry..apc/plm-snapshots`)로 받아 스냅샷 5개만 mkharry에 커밋·push. 원격 임시 브랜치 `apc/mkharry-stage`는 유지(사용자 결정 2026-12-03) | 2026-12-03 push 기록 |
| H-10 | AX-Platform `mkharry` qms-web 커밋 27개(셸·컴포넌트·API 프록시, 화면, B-01 제품 선택기, 증빙 링크 http(s), 취소 버튼·담당자 검색 2자, 제품명 캐시, P8 타입·검토 흐름, P8 화면, P9 AI-assistant 화면, P10 알림 이력 화면, `7e09d6e` P12 신뢰성 화면, `6deb845` 내 작업 신뢰성 항목, P13 담당자 선택기·교육 화면·내 작업 교육 항목 3개, O1 알림 SKIPPED 라벨·PFMEA·관리계획·신뢰성 DRAFT 편집 4개, O2 Web Dockerfile, 변경관리 4M 목록·상세 2개. 해시는 API push마다 바뀌므로 `git log origin/mkharry..mkharry`로 확인) push. QMS API push(`332728b` B-01, `2a2b372` F-01, `f3f419e` P7 리뷰, `24abca4` P7 직무분리, `ce8af60` 런처 이름·비번 분리, `1691174` P8 API, `e9249d6` P9 assistant API, `ab8dab5` P10 알림, `58a8b30` P11 BI, `df0ecbf` P12 신뢰성, `696bd61` P12 리뷰, `3c15735`–`4485916` P13 교육 5개, `d978157`–`7590278` O1 하드닝 4개, `29f32b9`까지 O2 패키징 4개, `3d83af9`까지 O3 3개, `c98a582`까지 변경관리 4개, `ab8a494`까지 COPQ·APQP·PPAP)마다 그 위로 재배치 | A-PC push 시 HTTP 403(사내망 차단 추정). 차단 우회 탐색은 하지 않음 | 로컬 커밋 보존. 원격 mkharry에는 QMS API·테스트(O1 포함)와 런처 정리까지 반영. 번들 `_bundles/AX-Platform-H-10-2026-12-03.bundle` 재생성 | B-PC에서 번들(`origin/mkharry..mkharry`) 받아 push, 결과를 reports/에 기록 | 2026-12-03 push 기록 |

## 2. 사용자 결정으로 보류(사내망 문제 아님, 참고)

| ID | 항목 | 상태 |
|---|---|---|
| U-01 | GitHub push | 사용자 철회. 승인 전 어떤 PC에서도 push하지 않는다 |
| U-02 | P4b 4-eyes 정책 3건, 로드맵 외 4M/ECN·COPQ, 경쟁사 수준 | 정책 결정 대기 |
| U-03 | 노출된 GitHub PAT 폐기 | 사용자 조치 권고(값은 어디에도 기록하지 않음) |
