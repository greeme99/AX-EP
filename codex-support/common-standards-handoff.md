<!-- Codex Engineering TF에 AX-EP 전사 공통 개발 표준 규칙집(AX-EP-STD-001 v1.1) 및 확정 포트 기준선을 전달하는 협업 문서다. -->
# AX-EP 전사 공통 개발 표준 전달 가이드 (Codex 수신용)

| 항목 | 내용 |
|---|---|
| 문서 ID | CODEX-HANDOFF-STD-001 |
| 기준 규칙집 | [dev-standards.md](file:///c:/Users/user/Downloads/Workspace/AX-EP/AX-Platform/platform/apps/all-in-one-portal/dev-standards.md) (`AX-EP-STD-001 v1.3`) |
| 연계 규격서 | [28_AX-EP_Mother_Module_Codex_Rust_개발협업가이드_v1.md](file:///c:/Users/user/Downloads/Workspace/AX-EP/Project_document/28_AX-EP_Mother_Module_Codex_Rust_개발협업가이드_v1.md) (`EDP-SPEC-028 v1.2`) |
| 전달일 | 2026-11-27 |
| 대상 모듈 | `AX-IMP` (`4110`), `AX-AMP` (`4120`), `AX-HRP` (`4130`) 및 향후 추가되는 모든 신규 모듈 |

---

## 1. 포트 충돌 문의에 대한 최종 확정 응답

`dev-standards.md` 3장 표기를 `EDP-SPEC-028` 승인 기준과 동일하게 정정 완료했습니다. 아래 포트 표가 **단일 최종 기준**입니다.

| 모듈 | REST API 포트 | Web UI 포트 | Keycloak Client | PostgreSQL 스키마 |
|---|---|---|---|---|
| **AX-IMP** | **`4110`** | **`3011`** (또는 포털 `imp.html`) | `ax-platform-web` (추후 `ax-imp-web`) | `imp` |
| **AX-AMP** | **`4120`** | **`3012`** (또는 포털 `amp.html`) | `ax-platform-web` (추후 `ax-amp-web`) | `amp` |
| **AX-HRP** | **`4130`** | **`3013`** (또는 포털 `hrp.html`) | `ax-platform-web` (추후 `ax-hrp-web`) | `hrp` |

JWT 가드, REST API, UI 연계, P-B5 관통 테스트는 모두 **IMP `4110` · AMP `4120` · HRP `4130`** 기준으로 구현하면 됩니다.

---

## 2. 전사 공통 UI · 인증 9대 필수 규칙

| 규칙 ID | 항목 | 기준 모듈 | 구현 요구사항 |
|---|---|---|---|
| `STD-UI-01` | **최근 접속 메뉴 5개** | AX-ERP | 메뉴 탭 바로 아래에 최근 접속 메뉴를 **최대 5개만** 표시하며 `ax_recent` 쿠키로 전 모듈 간 공유한다. 모듈 자체의 중복 최근/MDI 탭바는 두지 않는다. |
| `STD-UI-02` | **AX-EP 가기** | 공통 | 포털 첫 화면 외 모든 모듈 헤더 우측에 동일한 `AX-EP` 이동 버튼(집 아이콘 + 텍스트)을 둔다. |
| `STD-UI-03` | **메뉴 탭 폰트** | AX-EP | 메뉴 탭 텍스트는 `0.9rem`, `font-weight: 700` 으로 통일한다. |
| `STD-UI-04` | **화면 모드(라이트·다크)** | AX-EIS | EIS 알약형 토글과 공식 다크 팔레트(`#0f1117` 배경, `#1a1d27` 표면, `#22263a` 보조표면, `#2e3352` 테두리, `#e2e6f0` 텍스트, `#4f8ef7` 강조)를 따르며 `ax_theme` 쿠키로 동기화한다. 토글 배지는 헤더·드롭다운에 중복 두지 않고 **사용자 `설정(환경 설정) > 화면 · 알림 · 이력` (`화면 테마`) 내부에만** 단일 배치한다. |
| `STD-UI-05` | **홈 아이콘** | AX-MES | 메뉴 탭 첫 항목의 홈 아이콘은 `⌂` 문자나 텍스트 대신 AX-MES 표준 집 SVG 아이콘으로 통일한다. |
| `STD-UI-06` | **우측 상단 사용자 메뉴 (4대 표준 영역)** | AX-MES · 공통 | `AX-EP` 포털 포함 전 모듈 헤더 우측 끝에 요약 카드 + `내 정보`·`설정`·`로그아웃` 드롭다운을 제공한다. HRP SSOT 읽기전용 분리, 업무 기본값(`ax_defaults`)·결재위임(Out of Office)·언어/지역/고대비/화면 테마 토글/모듈 열기 방식(`ax_prefs.openMode`)·도움말·관리자 역할 가장·SSO 통합 로그아웃을 공통 지원한다. 별도 로그아웃·이름 배지를 중복 두지 않는다. |
| `STD-UI-08` | **사이드바 보이기·숨기기 및 폭 조절** | AX-ERP | 좌측 `<aside>` 머리글(`.sidebar-head` 등 `#1b2a57`)에 접기·펼치기 아이콘 버튼과 우측 경계 마우스 드래그 핸들을 제공한다. `140px` 미만 드래그 시 자동 닫힘(`56px`), `140px` 이상(`140~480px`)이면 자동 열림으로 동작하며 열림 폭(`ax_sidebar_w`)과 상태(`ax_sidebar`)를 전 모듈 간 저장·복원한다. (`ax-common.js` 가 `<aside>` 에 자동 장착) |
| `STD-UI-09` | **공지·알람 버튼 및 센터** | AX-MES | 헤더 우측 클러스터에 종 아이콘 + 미확인 빨간 배지를 두고 클릭 시 공지 등록(`+ 공지 등록`), 필터(`전체`/`공지사항`/`업무 알람`), `모두 읽음`, 상세/이동을 제공한다. 별도 중복 종 버튼을 두지 않는다. |
| `STD-AUTH-01` | **SSO · 개별 모듈 계정 단일화** | 공통 | 일반 사용자 아이디·비밀번호는 SSO, EP 링크 이동, 개별 모듈 접속에서 모두 동일한 Keycloak 계정을 사용한다. OIDC scope 는 `openid email profile ax-claims` 를 필수로 포함한다. |

---

## 3. 공통 셸 스크립트(`ax-common.js`) 연동 규약

Codex가 각 모듈 Web UI(`:3011`, `:3012`, `:3013` 또는 Rust 서빙 HTML)를 구현할 때 위 공통 규칙을 중복 구현하지 말고 공통 스크립트를 연결합니다. (`ax-common.js` 가 헤더 클러스터·공지/알람 센터·`<aside>` 사이드바 토글을 자동 주입)

```html
<!-- 1. 헤더: 현재 활성 메뉴명을 data-ax-current-menu 로 전달하면 최근 5개 메뉴가 정확히 기록된다 -->
<header class="ep-header" data-ax-current-menu="SSO·인증 프로토콜">
  ...
  <div class="ep-tools" data-ax-tools></div>
</header>

<!-- 2. 네비게이션: 첫 번째 홈 항목은 집 SVG 아이콘, 활성 탭은 aria-current="page" 또는 .active -->
<nav class="ep-nav" aria-label="모듈 메뉴">
  <a href="/" title="홈" aria-current="page">
    <svg class="ax-ico" viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"/><path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/></svg>
  </a>
  ...
</nav>

<!-- 3. 인증 후 사용자 정보, 로그아웃 훅, 모듈 알람 훅 제공 + 공통 스크립트 1줄 로드 -->
<script>
  window.AX_USER = { name: "홍길동", email: "gdhong@ax-enterprise.com" };
  window.AX_LOGOUT = async () => { /* 로컬 세션·토큰 정리 후 ax-common.js 가 Keycloak 로그아웃 이어서 수행 */ };
  window.AX_NOTIFICATIONS = [
    { id: "imp-sync-err", kind: "alarm", tag: "연계", title: "I/F 지연 건 확인", desc: "파이프라인 재시도 대기 건이 있습니다.", time: "방금", url: "/imp.html" }
  ];
</script>
<script src="http://localhost:3010/ax-common.js?v=4" defer></script>
```

---

## 4. 기존 아키텍처·데이터·보안 필수 규칙 요약

1. **인증·JWT 검증 (`STD-ARC-06`):** Keycloak JWKS(`http://localhost:8081/realms/ax-enterprise/protocol/openid-connect/certs`) RS256 서명, `iss`, `exp`, `azp`, `openid` scope 를 검증한다. 자체 사용자 테이블·자체 비밀번호 인증을 만들지 않는다.
2. **API 계약 (`STD-ARC-04`):** `/api/v1/{imp|amp|hrp}/...` 경로, RFC 9457 오류 응답, 쓰기 요청 `Idempotency-Key` 헤더, JSON 스네이크/카멜 규약을 OpenAPI 스펙에 맞춰 고정한다.
3. **데이터 격리 (`STD-ARC-07`):** PostgreSQL `:15432/axedp` 내 독립 스키마(`imp`, `amp`, `hrp`)만 접근한다. 타 스키마 직접 JOIN·FK·Dual Write 를 금지한다.
4. **CloudEvents 1.0 (`STD-ARC-05`):** 변경 이벤트는 Event Archive(`http://localhost:4050/api/v1/internal/events/archive`)로 발행하며 `id` 기반 멱등성을 보장한다.
5. **무우회 E2E 검증 (`STD-ARC-08`):** DB 직접 INSERT 나 인증 우회 없이 Keycloak 실제 토큰으로 Gate 1~4 를 관통 검증한다.

---

## 5. AX-IMP 의 규칙집 관리 및 업데이트 의무

- **단일 원본.** [dev-standards.md](file:///c:/Users/user/Downloads/Workspace/AX-EP/AX-Platform/platform/apps/all-in-one-portal/dev-standards.md) 가 전사 규칙집의 단일 원본이다.
- **IMP 백엔드 구현 항목.** `AX-IMP` Rust 서비스(`:4110`)는 `GET /api/v1/imp/standards` 와 `PUT /api/v1/imp/standards` (관리자 Role 전용)를 제공하여 포털 `6. 개발 표준 규칙집` 탭에서 조회·개정하고 `imp.audit_logs` 에 변경 감사 이력을 남긴다(상세 계약은 `EDP-SPEC-028` 5.4절 참조).
- **신규 모듈 착수 게이트.** 앞으로 추가되는 모든 모듈은 `dev-standards.md` 8장의 10개 체크리스트 항목을 착수 전·완료 시 점검하고 9장 준수 현황표에 등록한다.
