# AX-EP (Enterprise Digital Operating System)

> **"우리는 ERP를 구축하는 것이 아니라, Enterprise Digital Operating System을 구축한다."**

전자제조기업의 전 핵심 가치 사슬(Sales → PLM → R&D → APS/MRP → SCM → MES → Quality → WMS → ERP → EIS)을 통합하는 **AI 기반 Enterprise Digital Platform**과 **Antigravity · Codex · Claude 멀티에이전트 협업 워크스페이스**입니다.

---

## 1. 플랫폼 개요 및 16개 저장소 · 포트 토폴로지

루트 저장소 `greeme99/AX-EP.git` 아래 **15개 독립 서브모듈 레포지토리**가 `.gitmodules` 로 연결되어 있습니다.

### 1.1 Mother · 플랫폼 공통 인프라 (4개 저장소)

| 모듈 | 저장소 (`greeme99/*`) | Web | Backend API | 주요 역할 |
|---|---|---:|---:|---|
| **`AX-EP` (Root)** | `AX-EP` | `3010` | - | 통합 포털 진입점 · All-in-One 런처 · 하네스/문서 루트 |
| **`AX-Platform`** | `AX-Platform` | `3010` | MDM `4010` · Archive `4050` | 공통 UI 스크립트(`ax-common.js`), 표준 규칙집(`dev-standards.md`), Rust 크레이트(`services/ax-*`), Keycloak(`8081`), PostgreSQL(`15432`) |
| **`AX-IMP`** | `AX-IMP` | `3011` (`imp.html`) | `4110` (Rust) | IT Management Portal — SSO 정책 · I/F 관제 · 개발 표준 규칙집 관리 |
| **`AX-AMP`** | `AX-AMP` | `3012` (`amp.html`) | `4120` (Rust) | Admin Management Portal — RBAC 권한 · 테넌트 · 마스터 관리 |
| **`AX-HRP`** | `AX-HRP` | `3013` (`hrp.html`) | `4130` (Rust) | Human Resource Portal — 인사·조직·근태·급여 SSOT |

### 1.2 기간 업무 시스템 · 설계 문서 (12개 저장소)

| 모듈 | 저장소 (`greeme99/*`) | Web | Backend API | Keycloak Client | 비고 |
|---|---|---:|---:|---|---|
| **`AX-FPnMRP`** | `AX-FPnMRP` | `3006` | `4140` (Rust) | `(예정) ax-fpnmrp-web` | 구 `AX-PP_MRP` 리네임 · **Asprova APS+SCP 벤치마크** (`frePPLe` + `OR-Tools CP-SAT` + `Timefold` 3-Tier 엔진) |
| **`AX-ERP`** | `AX-ERP` | `5183` | `4020`, `8000` | `ax-erp-web` | 재무·구매·물류·회계 백본 |
| **`AX-MES`** | `AX-MES` | `3000` | `4000` | `ax-mes-web` | 제조 실행 · 공정 제어 · 공통 알람/사이드바 기준 |
| **`AX-PLM`** | `AX-PLM` | `3001` | `4040` | `(예정) ax-plm-web` | 제품 수명주기 관리 (독립 Core Domain) |
| **`AX-WMS`** | `AX-WMS` | `3002` | `4030` | `(예정) ax-wms-web` | 창고 · 입출고 · 물류 실행 |
| **`AX-CRM`** | `AX-CRM` | `3003` | `4060` | `(예정) ax-crm-web` | 고객 · 영업 파이프라인 · CS |
| **`AX-QMS`** | `AX-QMS` | `3004` | `4070` | `(예정) ax-qms-web` | 검사기준 · SPC · 품질 운영 |
| **`AX-R&D`** | `AX-RnD` | `3007` | `4080` | `ax-rnd-web` | 연구개발 · 기술 자산 (폴더명 `AX-R&D`, 원격 `AX-RnD.git`) |
| **`AX-EIS`** | `AX-EIS` | `3008` | `4100` | `(예정) ax-eis-web` | 경영 대시보드 · TV/모니터 프리젠테이션 시나리오 모드 (`[H]` 단축키 HUD) |
| **`AX-SCM`** | `AX-SCM` | `3009` | `4090` | `(예정) ax-scm-web` | 공급망 계획 · SOP · 예외 관제 |
| **`Project_document`** | `Project_document` | - | - | - | `EDP-SPEC-001 ~ 029`, ADR, 통합개발계획서 |

---

## 2. 전사 개발 표준 (`AX-EP-STD-001 v1.3`) 및 기술 스택

단일 기준 문서는 [dev-standards.md](AX-Platform/platform/apps/all-in-one-portal/dev-standards.md) 이며, 전 모듈 UI 표준은 [ax-common.js](AX-Platform/platform/apps/all-in-one-portal/ax-common.js) 가 한 줄 로드로 일괄 주입합니다.

- **UI 공통 표준 (`STD-UI-00 ~ 09`)**
  - `STD-UI-00` — 3단 레이아웃(60px GNB `#111b3d`, 52px 메뉴 탭바 `#1b2a57`, 사이드바 `#1b2a57`), 한국어 문장 끝 콜론 금지
  - `STD-UI-01 ~ 05` — 최근 접속 메뉴 5개 공유 바, `AX-EP` 홈 이동 버튼, `0.9rem`/`700` 탭 폰트, 환경설정 단일 라이트·다크 테마 토글(공식 시맨틱 팔레트), 집 SVG 홈 아이콘
  - `STD-UI-06` — 글로벌 4대 영역 사용자 메뉴(내 정보·업무 기본값·환경 설정·지원/로그아웃) 및 포털 모듈 열기 방식(`openMode` 현재 창 대체/새 창) 전환
  - `STD-UI-08` — 좌측 사이드바 `PanelLeft` 접기·펼치기 + 드래그 폭 조절(`140~480px`, `140px` 미만 자동 접힘, `ax_sidebar_w` 쿠키 동기화)
  - `STD-UI-09` — GNB 우측 공통 공지·알람 종 센터(`window.AX_NOTIFICATIONS` 연동)
- **인증 표준 (`STD-AUTH-01 ~ 06`)** — Keycloak(`8081`) OIDC Authorization Code + PKCE(`openid email profile ax-claims`) 단일 계정 인증
- **Rust 백엔드 표준 (`EDP-SPEC-028` · `EDP-SPEC-029`)** — `Axum 0.7` + `Tokio 1.38` + `SQLx 0.8`(PostgreSQL `:15432`) + `jsonwebtoken 9.3`(JWKS 1ms 캐시) + CloudEvents v1.0(`:4050`), `AX-FPnMRP` 3-Tier(`frePPLe` + `OR-Tools CP-SAT` + `Timefold`) 순수 Rust 수리 엔진

---

## 3. 새 PC Quick Start (Clean Clone · Windows · `D:` 드라이브 · WSL2)

새 PC에서는 구버전 소스를 수동 병합하지 않고 **GitHub Clean Clone + 부트스트랩 스크립트**로 일괄 구축합니다. 상세 가이드는 [ORCA-ORCHESTRATION-GUIDE.md](ORCA-ORCHESTRATION-GUIDE.md) 및 [WINDOWS-MIGRATION.md](WINDOWS-MIGRATION.md) 를 참고합니다.

### 3.1 Windows / `D:\Workspace\AX-EP` 원클릭 이행 절차

```powershell
# 1) Git 전역 정규화 (Windows 실행비트·개행·긴 경로 오탐 방지)
git config --global core.filemode false
git config --global core.autocrlf false
git config --global core.longpaths true
git config --global core.quotepath false
git config --global init.defaultBranch main

# 2) 루트 + 15개 서브모듈 일괄 클론
git clone --recurse-submodules https://github.com/greeme99/AX-EP.git D:\Workspace\AX-EP
cd D:\Workspace\AX-EP
git submodule foreach --recursive "git checkout main 2>/dev/null || true"

# 3) 반자동 부트스트랩 (32GB .wslconfig, Google Drive .env/DB 복원, Node/Prisma/Python 재설치, Rust 테스트)
powershell -ExecutionPolicy Bypass -File .\scripts-win\bootstrap-new-pc.ps1 `
  -WorkspaceRoot "D:\Workspace" `
  -GDriveMigrationDir "G:\내 드라이브\AX-EP_PC_Migration_20261127" `
  -SkipClone
```

- **`C:` 드라이브 용량 절약 팁.** Rust/pnpm/npm/pip 캐시와 공용 Cargo 빌드 대상은 `D:\DevCache` 로 분리(`CARGO_TARGET_DIR=D:\DevCache\cargo-target`)하면 4대 Rust 서비스 빌드 시 약 6GB를 절감합니다.
- **Google Drive 미업로드 이행 번들.** `.env*`, 로컬 SQLite DB(`erp.db`, `dev.db`) 및 `.gitignore` 제외 파일은 `G:\내 드라이브\AX-EP_PC_Migration_20261127\` 내 `restore-from-gdrive.ps1` 로 원본 상대경로에 자동 복원됩니다.
- **선별 서버 기동 (32GB 권장).**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\AX-Platform\platform\infra\keycloak\sync-sso-local.ps1
  powershell -ExecutionPolicy Bypass -File .\scripts-win\start-all-servers.ps1 -Root "D:\Workspace\AX-EP" -Only EP,FPnMRP,MES,ERP,EIS -NoBrowser
  ```

### 3.2 WSL2 Ubuntu(`D:` 드라이브 `ext4.vhdx`) 활용 시

Windows NTFS(`/mnt/d/...`) 대신 Ubuntu 내부 `~/workspace/AX-EP` 에 클론하면 Visual Studio Build Tools 없이 `build-essential pkg-config libssl-dev` 만으로 Rust 4대 서비스와 `.sh` 스크립트 전체가 고속 네이티브로 실행됩니다.

---

## 4. Orca × 3대 CLI 멀티에이전트 오케스트레이션 체계

Orca 워크스페이스에서 Git Worktree 로 작업을 격리하고 **Antigravity (`agy`)** 를 메인 오케스트레이터로, **Codex (`codex`)** 와 **Claude (`claude`)** 를 전문 실행 워커로 운영합니다.

| 역할 | CLI | 소유 및 쓰기 범위 | 절대 비간섭 범위 |
|---|---|---|---|
| **메인 오케스트레이터** | `agy` | `Project_document/`, `all-in-one-portal/`(`ax-common.js`, `dev-standards.md`), 루트 `AX-EP`(`.gitmodules`), E2E 관통 검증 및 최종 병합·Push | 타 에이전트 진행 중 Worktree |
| **Rust · 시스템 워커** | `codex` | `AX-Platform/services/ax-{imp,amp,hrp,fpnmrp}`, `AX-IMP`, `AX-AMP`, `AX-HRP`, `codex-support/` | `CLAUDE.md`, `.claude/`, `platform/packages/` |
| **도메인 풀스택 워커** | `claude` | `AX-ERP`, `AX-MES`, `AX-SCM`, `AX-R&D`, `AX-PLM/WMS/CRM/QMS`, `AX-FPnMRP`(Web), `.claude/` | `codex-support/`, `AX-Platform/services/ax-*` |

### 핵심 개발 · 비용 최적화 원칙 (`/cost-engineering` & 코딩 10조)
1. **Business & Architecture First.** 항상 `Business → Process → Domain → Data → Event → API → UI → Code` 순으로 설계합니다.
2. **선행 명확화 및 단순성.** 모호한 스펙은 `grill-me` 로 먼저 확정하고, `ponytail`(최소 구현) + `caveman`(핵심 Diff·검증 위주 응답)으로 과설계와 토큰 낭비를 차단합니다.
3. **온디맨드 로딩 · 과다 압축 금지.** 매 턴 전체 지침 재읽기와 불필요한 `/compact` 를 금지하며, 세션 전환 시에만 `HANDOFF_CONTEXT.md` 또는 `ai-memory` 핸드오프로 핵심 상태를 인계합니다.
4. **외과적 변경 및 검증 후 완료.** 요청과 직결된 범위만 수정하고, 모든 변경 뒤 테스트(`cargo test` / `vitest` / `tsc` / `pytest`) 실행 결과를 확인한 뒤 시맨틱 커밋합니다.

---

## 5. 주요 운영 스크립트 · 문서 일람

```text
AX-EP/
├── README.md                        플랫폼 및 멀티에이전트 종합 안내 (본 문서)
├── ORCA-ORCHESTRATION-GUIDE.md      32GB Windows/D:/WSL2 이행 및 Orca(agy·codex·claude) 운영 가이드
├── WINDOWS-MIGRATION.md             macOS → Windows 이행 기록 및 규칙
├── AGENTS.md / CLAUDE.md            전역 코딩 10조, Cost Engineering, 협업 경계선
├── .gitmodules / .gitattributes     15개 서브모듈 매핑 및 크로스플랫폼 개행 규약
└── scripts-win/
    ├── bootstrap-new-pc.ps1         새 PC 원클릭 부트스트랩 (클론·GDrive 복원·의존성·Rust 테스트)
    ├── setup-windows.ps1            Node(pnpm/npm), Prisma DLL, Python venv 재구성
    ├── start-all-servers.ps1        모듈별 선별 서버 기동 (-Only / -NoBrowser)
    ├── stop-all-servers.ps1         포트 기반 서버 안전 종료
    └── verify-windows.ps1           Windows 네이티브 바이너리 · Git 설정 검증
```
