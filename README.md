# AX-EP (Enterprise Digital Operating System)

> **"우리는 ERP를 구축하는 것이 아니라, Enterprise Digital Operating System을 구축한다."**

전자제조기업의 전 핵심 가치 사슬(Sales → PLM → R&D → PM → APS/MRP → SCM → MES → Quality → EHS → WMS → ERP → EIS)을 통합하는 **AI 기반 Enterprise Digital Platform**과 **Antigravity · Codex · Claude 멀티에이전트 협업 워크스페이스**입니다.

---

## 1. 플랫폼 개요 및 저장소 · 포트 토폴로지

루트 저장소 `greeme99/AX-EP.git` 아래 **독립 서브모듈 및 독립 모듈 레포지토리(`AX-PM`, `AX-EHS` 포함)**가 운영되며, 전 모듈이 중앙 PostgreSQL(`ax-postgres :15432`)과 표준 마스터데이터(`MASTER_DATA_STANDARD.md v1.5`)로 통합됩니다.

### 1.1 Mother · 플랫폼 공통 인프라

| 모듈 | 저장소 (`greeme99/*`) | Web | Backend API | DB / 스키마 | 주요 역할 |
|---|---|---:|---:|---|---|
| **`AX-EP` (Root)** | `AX-EP` | `3010` | - | - | 통합 포털 진입점 · All-in-One 런처 · 하네스/표준/대사 스크립트 루트 |
| **`AX-Platform`** | `AX-Platform` | `3010` | MDM `4010` · Archive `4050` | PG `axedp.{mdm,archive}` | 공통 UI(`ax-common.js`), 표준 규칙집(`dev-standards.md`), Rust Mother(`services/ax-*`), Keycloak(`8081`), PG(`15432`), Redis(`16379`) |
| **`AX-IMP`** | `AX-IMP` | `3011` (`imp.html`) | `4110` (Rust) | PG `axedp.imp` | IT Management Portal — SSO 정책 · I/F 관제 · 개발 표준 규칙집 관리 (안 B 정적 UI 예외) |
| **`AX-AMP`** | `AX-AMP` | `3012` (`amp.html`) | `4120` (Rust) | PG `axedp.amp` | Admin Management Portal — RBAC 권한 · 테넌트 · 조직/사원 동기화 (안 B 정적 UI 예외) |
| **`AX-HRP`** | `AX-HRP` | `3013` (`hrp.html`) | `4130` (Rust) | PG `axedp.hrp` | Human Resource Portal — 부서·사원 마스터 SSOT (안 B 정적 UI 예외) |

### 1.2 기간 업무 시스템 · 설계 문서

| 모듈 | 저장소 (`greeme99/*`) | Web | Backend API | Keycloak Client | DB / 스키마 | 비고 |
|---|---|---:|---:|---|---|---|
| **`AX-FPnMRP`** | `AX-FPnMRP` | `3006` | `4140` (Rust) | `(예정) ax-fpnmrp-web` | PG `axedp.ppmrp` | **Asprova APS+SCP 벤치마크** (`frePPLe` + `OR-Tools CP-SAT` + `Timefold` 3-Tier 엔진) |
| **`AX-ERP`** | `AX-ERP` | `5183` | `4020`, `8000` | `ax-erp-web` | PG `axedp.erp` · `erp_proto` | 재무·구매·물류·회계 백본 (`:4020` Platform + `:8000` FastAPI PG `erp_proto`) |
| **`AX-MES`** | `AX-MES` | `3000` | `4000` | `ax-mes-web` | PG `mes_db` | 제조 실행 · 공정/설비 SSOT · QMS G10 품질코드 Projection 소비자 |
| **`AX-PLM`** | `AX-PLM` | `3001` | `4040` | `(예정) ax-plm-web` | PG `axedp.plm` | 제품 수명주기 관리 (`PLM → MDM` 위임 원천) |
| **`AX-PM`** | `AX-PM` | `3005` | `3005` (Next) | `(예정) ax-pm-web` | PG `axedp.pm` | 기술특허 게이트 · MDM 품목/HRP 부서·사원 동기화 소비자 |
| **`AX-WMS`** | `AX-WMS` | `3002` | `4030` (Rust) | `ax-wms-web` | PG `axedp.wms` | 창고/로케이션 SSOT · Rust 6-Crate + Next.js standalone 전환(`ADR-027`, 독립 Git) |
| **`AX-CRM`** | `AX-CRM` | `3003` | `4060` (Rust) | `ax-crm-web` | PG `axedp.crm` | 고객 · 영업 파이프라인 · CS (Rust Axum 정적 UI, 확장 시 안 A 전환 예정) |
| **`AX-QMS`** | `AX-QMS` | `3004` | `4070` | `ax-qms-web` | PG `axedp.qms` | 검사기준 · SPC · CAPA · 불량/검사특성 코드(G10) SSOT |
| **`AX-EHS`** | `AX-EHS` | `3014` | `4150` (Rust) | `ax-ehs-web` | PG `axedp.ehs` | 국내외 7개 사업장 환경안전보건 · Rust 6-Crate + Next.js standalone 신규 온보딩(`ADR-027`, 독립 Git) |
| **`AX-R&D`** | `AX-RnD` | `3007` | `4080` | `ax-rnd-web` | PG `axplatform` | 연구개발 · 기술 자산 · MDM 품목/거래처 참조 소비자 |
| **`AX-EIS`** | `AX-EIS` | `3008` | `4100` | `(예정) ax-eis-web` | PG `axedp.eis` | 경영 대시보드 · `eis-web` Next.js 16 standalone 전환 완료(`ADR-026`, 독립 Git) |
| **`AX-SCM`** | `AX-SCM` | `3009` | `4090` | `(예정) ax-scm-web` | PG `axedp.scm` | 공급망 계획 · S&OP · MDM 품목/거래처 PG 영속 동기화 |
| **`Project_document`** | `Project_document` | - | - | - | - | `EDP-SPEC-001 ~ 032`, `ADR-001 ~ 027`, 통합개발계획서 |

---

## 2. 전사 개발 표준 (`AX-EP-STD-001 v1.7`) 및 기술 스택

단일 기준 문서는 [dev-standards.md](AX-Platform/platform/apps/all-in-one-portal/dev-standards.md) 이며, 기준정보·동기화 기준 정본은 [MASTER_DATA_STANDARD.md](docs/orchestrator/MASTER_DATA_STANDARD.md), 아키텍처 결정 정본은 [06_Platform_Standard_ADR_v1.md](Project_document/06_Platform_Standard_ADR_v1.md) 입니다. 전 모듈 UI 표준은 [ax-common.js](AX-Platform/platform/apps/all-in-one-portal/ax-common.js) 가 한 줄 로드로 일괄 주입합니다.

- **프론트엔드 표준 (`STD-ARC-01`, `ADR-026`)**
  - 기간 업무·복잡 UI(`EHS`, `EIS`, `WMS`, `ERP`, `MES`, `PLM`, `PM`, `QMS`, `FPnMRP`, `R&D`, `SCM`, `CRM` 확장)는 **Next.js LTS + React 19 + TypeScript strict + Tailwind (`output: 'standalone'` 경량 서빙)** 를 필수로 적용합니다.
  - 관리·설정·단순 CRUD 중심의 Mother 모듈(`AX-IMP`, `AX-AMP`, `AX-HRP`)과 공통 스크립트 서빙용 `AX-EP Portal` 은 정적 HTML + 순수 JS(안 B) 예외를 공식 허용합니다.
- **UI 공통 표준 (`STD-UI-00 ~ 09`)**
  - `STD-UI-00` — 3단 레이아웃(60px GNB `#111b3d`, 52px 메뉴 탭바 `#1b2a57`, 사이드바 `#1b2a57`), 한국어 문장 끝 콜론 금지
  - `STD-UI-01 ~ 05` — 최근 접속 메뉴 5개 공유 바, `AX-EP` 홈 이동 버튼, `0.9rem`/`700` 탭 폰트, 환경설정 단일 라이트·다크 테마 토글(공식 시맨틱 팔레트), 집 SVG 홈 아이콘
  - `STD-UI-06` — 글로벌 4대 영역 사용자 메뉴(내 정보·업무 기본값·환경 설정·지원/로그아웃) 및 포털 모듈 열기 방식(`openMode` 현재 창 대체/새 창) 전환
  - `STD-UI-08` — 좌측 사이드바 `PanelLeft` 접기·펼치기 + 드래그 폭 조절(`140~480px`, `140px` 미만 자동 접힘, `ax_sidebar_w` 쿠키 동기화)
  - `STD-UI-09` — GNB 우측 공통 공지·알람 종 센터(`window.AX_NOTIFICATIONS` 연동)
- **인증 표준 (`STD-AUTH-01 ~ 06`)** — Keycloak(`8081`) OIDC Authorization Code + PKCE(`openid email profile ax-claims`) 단일 계정 인증
- **Rust 백엔드 표준 (`STD-ARC-10`, `EDP-SPEC-028`, `ADR-027`)** — `Axum` + `Tokio` + `SQLx`(PostgreSQL `:15432`) + Cargo Workspace 멀티 Crate(`IMP`, `AMP`, `HRP`, `FPnMRP`, `CRM`, `EHS`, `WMS` 7개 모듈 적용), CloudEvents v1.0(`:4050`)
- **DB 단일화 및 마스터데이터 표준 (`STD-ARC-11 ~ 13`, `ADR-025`)**
  - 전 모듈 운영 DB는 중앙 **PostgreSQL(`ax-postgres :15432`) 100% 단일화**(`axedp` 스키마 분리 + 독립 DB `mes_db`/`axplatform`/`erp_proto`)를 적용하며, 운영 환경에서 SQLite·로컬 파일 JSON 캐시 사용을 금지합니다.
  - 표준 회사코드 `AX`, 사업장 `P01`/`P02` 기준으로 영역별 SSOT(MDM·WMS·MES·HRP·QMS G10)와 소비자 4대 불변식(`event_id` 멱등, 이중 키 Upsert, 단조 버전 가드 `NOOP_STALE`, `snapshot` Pull)을 강제하며, 중형 E2E 샘플 마스터 데이터 적재 후 [verify-master-sync.sh](scripts/verify-master-sync.sh) 로 전 모듈 대사(**PASS 59 / FAIL 0**)를 검증합니다.

---

## 3. Quick Start (Clean Clone · Windows · WSL2)

새 PC에서는 구버전 소스를 수동 병합하지 않고 **GitHub Clean Clone + 부트스트랩 스크립트**로 일괄 구축합니다. 상세 가이드는 [ORCA-ORCHESTRATION-GUIDE.md](ORCA-ORCHESTRATION-GUIDE.md) 및 [WINDOWS-MIGRATION.md](WINDOWS-MIGRATION.md) 를 참고합니다.

### 3.1 Windows / `D:\Workspace\AX-EP` 원클릭 이행 절차

```powershell
# 1) Git 전역 정규화 (Windows 실행비트·개행·긴 경로 오탐 방지)
git config --global core.filemode false
git config --global core.autocrlf false
git config --global core.longpaths true
git config --global core.quotepath false
git config --global init.defaultBranch main

# 2) 루트 + 서브모듈 일괄 클론
git clone --recurse-submodules https://github.com/greeme99/AX-EP.git D:\Workspace\AX-EP
cd D:\Workspace\AX-EP
git submodule foreach --recursive "git checkout main 2>/dev/null || true"

# 3) 반자동 부트스트랩 (32GB .wslconfig, Google Drive .env/DB 복원, Node/Prisma/Python 재설치, Rust 테스트)
powershell -ExecutionPolicy Bypass -File .\scripts-win\bootstrap-new-pc.ps1 `
  -WorkspaceRoot "D:\Workspace" `
  -GDriveMigrationDir "G:\내 드라이브\AX-EP_PC_Migration_20261127" `
  -SkipClone
```

- **`C:` 드라이브 용량 절약 팁.** Rust/pnpm/npm/pip 캐시와 공용 Cargo 빌드 대상은 `D:\DevCache` 로 분리(`CARGO_TARGET_DIR=D:\DevCache\cargo-target`)하면 Rust 서비스 빌드 시 약 6GB를 절감합니다.
- **Google Drive 미업로드 이행 번들.** `.env*`, 로컬 마이그레이션/백업 번들은 `G:\내 드라이브\AX-EP_PC_Migration_20261127\` 내 `restore-from-gdrive.ps1` 로 원본 상대경로에 자동 복원됩니다.
- **선별 서버 기동 (32GB 권장).**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\AX-Platform\platform\infra\keycloak\sync-sso-local.ps1
  powershell -ExecutionPolicy Bypass -File .\scripts-win\start-all-servers.ps1 -Root "D:\Workspace\AX-EP" -Only EP,FPnMRP,MES,ERP,EIS -NoBrowser
  ```

### 3.2 WSL2 Ubuntu 기동 · E2E 마스터 데이터 적재 및 대사 검증

Windows NTFS(`/mnt/d/...`) 대신 Ubuntu 내부 `~/workspace/AX-EP` 에 클론하면 `build-essential pkg-config libssl-dev` 만으로 Rust 서비스와 `.sh` 스크립트 전체가 고속 네이티브로 실행됩니다.

```bash
# 1) 전사 인프라(PG/Redis/Keycloak) 및 전 모듈 서비스 기동
bash start-wsl-all.sh

# 2) 중형 E2E 통합 샘플 마스터 데이터 멱등 적재 (SSOT API → Outbox Fan-Out)
SEED_FILE=AX-Platform/platform/infra/seeds/e2e-golden-master/e2e-sample-master.json \
  bash AX-Platform/platform/infra/seeds/e2e-golden-master/seed-golden-master.sh

# 3) 전 모듈 PostgreSQL·마스터데이터 동기화 정합성 대사 (PASS 59 / FAIL 0)
bash scripts/verify-master-sync.sh
```

---

## 4. Orca × 3대 CLI 멀티에이전트 오케스트레이션 체계

Orca 워크스페이스에서 Git Worktree 로 작업을 격리하고 **Antigravity (`agy`)** 를 메인 오케스트레이터로, **Codex (`codex`)** 와 **Claude (`claude`)** 를 전문 실행 워커로 운영합니다.

| 역할 | CLI | 소유 및 쓰기 범위 | 절대 비간섭 범위 |
|---|---|---|---|
| **메인 오케스트레이터** | `agy` | `Project_document/`, `all-in-one-portal/`(`ax-common.js`, `dev-standards.md`), 루트 `AX-EP`(`.gitmodules`), E2E 관통 검증 및 최종 병합·Push | 타 에이전트 진행 중 Worktree |
| **Rust · 시스템 워커** | `codex` | `AX-Platform/services/ax-{imp,amp,hrp,fpnmrp}`, `AX-IMP`, `AX-AMP`, `AX-HRP`, `AX-WMS`, `AX-EHS`, `codex-support/` | `CLAUDE.md`, `.claude/`, `platform/packages/` |
| **도메인 풀스택 워커** | `claude` | `AX-ERP`, `AX-MES`, `AX-SCM`, `AX-R&D`, `AX-PM`, `AX-EIS`, `AX-PLM/CRM/QMS`, `AX-FPnMRP`(Web), `.claude/` | `codex-support/`, `AX-Platform/services/ax-*` |

### 핵심 개발 · 비용 최적화 원칙 (`/cost-engineering` & 코딩 10조)
1. **Business & Architecture First.** 항상 `Business → Process → Domain → Data → Event → API → UI → Code` 순으로 설계합니다.
2. **선행 명확화 및 단순성.** 모호한 스펙은 `grill-me` 로 먼저 확정하고, `ponytail`(최소 구현) + `caveman`(핵심 Diff·검증 위주 응답)으로 과설계와 토큰 낭비를 차단합니다.
3. **온디맨드 로딩 · 과다 압축 금지.** 매 턴 전체 지침 재읽기와 불필요한 `/compact` 를 금지하며, 세션 전환 시에만 `HANDOFF_CONTEXT.md` 또는 `ai-memory` 핸드오프로 핵심 상태를 인계합니다.
4. **외과적 변경 및 검증 후 완료.** 요청과 직결된 범위만 수정하고, 모든 변경 뒤 테스트(`cargo test` / `vitest` / `tsc` / `pytest`) 실행 결과를 확인한 뒤 시맨틱 커밋합니다.

---

## 5. 주요 운영 스크립트 · 문서 일람

```text
AX-EP/
├── README.md                                  플랫폼 및 멀티에이전트 종합 안내 (본 문서)
├── ORCA-ORCHESTRATION-GUIDE.md                32GB Windows/D:/WSL2 이행 및 Orca(agy·codex·claude) 운영 가이드
├── WINDOWS-MIGRATION.md                       macOS → Windows 이행 기록 및 규칙
├── AGENTS.md / CLAUDE.md                      전역 코딩 10조, Cost Engineering, 협업 경계선
├── start-wsl-all.sh / stop-wsl-all.sh         WSL2 전 모듈 기동(EIS standalone 포함) 및 종료
├── .gitmodules / .gitattributes               서브모듈 매핑 및 크로스플랫폼 개행 규약
├── docs/orchestrator/
│   └── MASTER_DATA_STANDARD.md                전사 기준정보 표준 및 PG 단일화 정의서 (v1.5)
├── scripts/
│   ├── verify-master-sync.sh                  전 모듈 PG 기준정보 정합성 대사 (PASS 59 / FAIL 0)
│   └── run-e2e-c1-c6.sh                       E2E 비즈니스 시나리오 C1~C6 무우회 관통 테스트
└── scripts-win/
    ├── bootstrap-new-pc.ps1                   새 PC 원클릭 부트스트랩 (클론·GDrive 복원·의존성·Rust 테스트)
    ├── setup-windows.ps1                      Node(pnpm/npm), Prisma DLL, Python venv 재구성
    ├── start-all-servers.ps1                  모듈별 선별 서버 기동 (-Only / -NoBrowser)
    ├── stop-all-servers.ps1                   포트 기반 서버 안전 종료
    └── verify-windows.ps1                     Windows 네이티브 바이너리 · Git 설정 검증
```
