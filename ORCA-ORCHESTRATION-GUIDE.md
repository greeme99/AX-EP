# 32GB Windows PC 이행 및 Orca(agy · codex · claude) 멀티에이전트 오케스트레이션 가이드

이 문서는 구버전 소스가 있는 다른 **32GB RAM Windows PC**로 메인 개발환경을 신속하게 이행하고, **Rust 개발환경(MSVC + Rustup)**과 **Google Drive 미업로드 자산**을 복원한 뒤, **Orca**에서 **Antigravity(`agy`)를 메인 오케스트레이터**로 삼아 `codex` · `claude`를 협업시키는 표준 운영 가이드다.

---

## 1. 이행 전략 요약

1. **구버전 폴더 수동 패치 금지.** GitHub `greeme99/AX-EP.git` 및 15개 하위 레포(`AX-FPnMRP`, `AX-IMP`, `AX-AMP`, `AX-HRP`, `AX-Platform`, `AX-RnD` 등)가 모두 최신화·`.gitmodules` 등록 완료되었으므로, 구버전 폴더는 `AX-EP_legacy_backup_*`로 이름만 옮겨 백업하고 **Clean Clone**으로 받는다.
2. **GitHub 미업로드 파일은 Google Drive 번들로 1회 복원.** `.env*`, 로컬 SQLite DB(`*.db`), `>100MB` 바이너리 등 `.gitignore` 제외 파일은 `G:\내 드라이브\AX-EP_PC_Migration_20261127\`에서 `restore-from-gdrive.ps1`로 정확히 제자리에 복원한다.
3. **단일 스크립트 반자동화.** 저장소 내 [scripts-win/bootstrap-new-pc.ps1](scripts-win/bootstrap-new-pc.ps1) 하나로 Git 설정, 32GB WSL2 메모리 상한, 툴체인 설치, Clean Clone, Google Drive 복원, Node/Prisma/Python 재설치, Rust 4대 크레이트 검증까지 실행한다.

---

## 2. Phase 1 — 새 32GB Windows PC 사전 준비

### 2.1 Windows 긴 경로 해제 및 32GB 메모리 제한
관리자 PowerShell에서 최초 1회 실행한다.

```powershell
# 260자 경로 제한 해제 (재부팅 후 완전 반영)
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name "LongPathsEnabled" -Value 1
```

32GB RAM 환경에서 Docker(PostgreSQL + Keycloak), Next.js, Rust 컴파일, Orca, 3대 AI CLI를 동시에 띄울 때 WSL2 메모리 독점을 막기 위해 `%USERPROFILE%\.wslconfig`를 다음 값으로 고정한다(`bootstrap-new-pc.ps1`이 자동 생성).

```ini
[wsl2]
memory=8GB
processors=6
swap=4GB
autoMemoryReclaim=gradual
```

### 2.2 Rust 개발환경 구축 (`ax-imp`, `ax-amp`, `ax-hrp`, `ax-fpnmrp` 필수)
Windows에서 `sqlx`, `ring`, `windows-sys` 크레이트를 빌드하려면 **Visual Studio 2022 Build Tools (C++)**가 필요하다.

```powershell
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --override "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
winget install --id Rustlang.Rustup -e
# 새 터미널을 연 뒤 확인
rustup default stable-x86_64-pc-windows-msvc
rustup component add rustfmt clippy
cargo install sqlx-cli --no-default-features --features postgres
```

---

## 3. Phase 2 — 원클릭 부트스트랩 실행 (`bootstrap-new-pc.ps1`)

GitHub CLI(`gh auth login` — `greeme99` 계정) 로그인 및 Google Drive Desktop(`G:\내 드라이브`) 동기화 완료 후 아래 명령을 실행한다.

```powershell
# AX-EP 저장소가 아직 없다면 bootstrap 스크립트만 먼저 받거나, 전체 클론 후 실행한다.
git clone --recurse-submodules https://github.com/greeme99/AX-EP.git "$env:USERPROFILE\Downloads\Workspace\AX-EP"
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Workspace\AX-EP\scripts-win\bootstrap-new-pc.ps1" -SkipClone
```

이미 스크립트를 별도로 복사해 둔 상태에서 구버전 `AX-EP` 백업부터 한 번에 진행하려면 `-SkipClone` 없이 실행한다.

| 옵션 | 설명 |
|---|---|
| `-WorkspaceRoot <경로>` | 기본값 `$env:USERPROFILE\Downloads\Workspace` |
| `-GDriveMigrationDir <경로>` | 기본값 `G:\내 드라이브\AX-EP_PC_Migration_20261127` |
| `-SkipToolchain` / `-SkipRust` | 이미 Git/Node/Python/Rust가 설치된 경우 건너뜀 |
| `-SkipClone` | 이미 `git clone --recurse-submodules`를 마친 경우 건너뜀 |
| `-IncludeLarge` | `03_large_files_over_100mb`(`codex` 100MB+ 바이너리 등)까지 함께 복원 |
| `-StartServers` | 검증 완료 후 `EP, FPnMRP, MES, ERP, EIS` 서버 자동 기동 |

### 3.1 SSO · Rust API · 32GB 선별 서버 기동
```powershell
# Docker Desktop 기동 후 PostgreSQL(:15432) · Keycloak(:8081) SSO 동기화
powershell -ExecutionPolicy Bypass -File AX-Platform\platform\infra\keycloak\sync-sso-local.ps1

# 32GB 메모리 기준 권장 선별 기동 (전체 11개 동시 기동 대신 핵심 모듈 위주 실행)
powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1 -Only EP,FPnMRP,MES,ERP,EIS -NoBrowser

# Rust 백엔드 실행 예시 (AX-FPnMRP :4140)
$env:CARGO_BUILD_JOBS = "4"
cargo run --manifest-path AX-Platform\services\ax-fpnmrp\Cargo.toml
```

---

## 4. Phase 3 — Orca × 3대 CLI (`agy`, `codex`, `claude`) 연결 구성

### 4.1 3대 CLI 설치 및 인증
- **Antigravity CLI (`agy`)** — Antigravity 설치 후 `agy` 실행해 Google 계정 인증 (설정 파일 `~/.gemini/antigravity-cli/settings.json`)
- **Codex CLI (`codex`)** — `npm install -g @openai/codex` → `codex login`
- **Claude Code CLI (`claude`)** — `npm install -g @anthropic-ai/claude-code` → `claude` 로그인

하네스 동기화가 필요하면 루트에서 `scripts-win\init-agents.ps1` 및 `scripts-win\init-codex.ps1`를 실행한다.

### 4.2 Orca 워크스페이스 4-패널 토폴로지
Orca에서 루트 `AX-EP` 워크스페이스를 열고 각 에이전트가 **서로 다른 Git Worktree** 위에서 동작하게 분리해 파일 잠금·브랜치 충돌을 차단한다.

| Orca 탭 | 연결 CLI | 담당 작업 경로 및 브랜치 | 전담 역할 |
|---|---|---|---|
| **Tab 1 (Orchestrator)** | `agy` | `AX-EP` 루트 (`main`) | 아키텍처 설계, `EDP-SPEC-*` 작성, 공통 UI(`ax-common.js` · `dev-standards.md`), 작업 브리핑, E2E 검증, 최종 Submodule 병합·Push |
| **Tab 2 (Rust Worker)** | `codex` | `AX-Platform` worktree (`feat/codex-*`), `AX-IMP`, `AX-AMP`, `AX-HRP` | Rust(`Axum` + `SQLx` + `jsonwebtoken`) 서비스 구현, DDL 마이그레이션, `cargo test` |
| **Tab 3 (Domain Worker)** | `claude` | `AX-ERP`, `AX-MES`, `AX-SCM`, `AX-R&D`, `AX-FPnMRP` worktree (`feat/claude-*`) | 기간계 도메인 로직, Next.js/FastAPI/NestJS 화면·API, `vitest`/`pytest`/`tsc` |
| **Tab 4 (Runtime)** | PowerShell | `AX-EP` 루트 | Docker(`15432`/`8081`), Rust API(`4110~4140`), 웹 서버 로그 모니터링 |

---

## 5. Phase 4 — Antigravity 메인 오케스트레이터 협업 프로토콜

### 5.1 파일 소유권 비간섭 규칙
- **Antigravity (`agy`)** 는 플랫폼 표준(`dev-standards.md`, `ax-common.js`, `Project_document/`)과 루트 서브모듈 포인터(`.gitmodules`)의 단일 게이트 역할을 맡는다.
- **Codex** 는 `CLAUDE.md`, `.claude/`, `AX-Platform/platform/packages/`를 직접 수정하지 않고, `services/ax-*` 및 `codex-support/` 안에서만 구현한다.
- **Claude** 는 `codex-support/` 및 `AX-Platform/services/ax-*` Rust 크레이트를 임의 변경하지 않는다.

### 5.2 5단계 표준 오케스트레이션 루프
1. **명세 확정 (`agy` + 사용자).** 요구사항이 모호하면 `agy`에서 `grill-me` 절차로 성공 기준을 확정한 뒤 API/DDL 계약서(`EDP-SPEC-*`)를 작성한다.
2. **Worktree 브리핑 분배 (`agy` → `codex`, `claude`).** Orca에서 각 에이전트용 Worktree 브랜치를 생성하고 대상 파일·계약·완료 검증 커맨드만 짧게 전달한다.
3. **병렬 구현 및 자체 검증 (`codex`, `claude`).** `codex`는 `cargo test`, `claude`는 `npm test` · `tsc --noEmit` 결과를 산출한다.
4. **교차 검증 (`agy`).** `agy`가 각 Worktree의 `git diff`와 라이브 HTTP/SSO/CloudEvents 관통 동작을 직접 검증한다.
5. **단일 게이트 병합 & Push (`agy`).** 검증을 통과한 브랜치만 `main`으로 병합·Push하고 마지막에 루트 `AX-EP` 서브모듈 포인터를 갱신한다.

### 5.3 `/cost-engineering` 토큰·메모리 최적화 규칙
- **과다 압축 금지.** 매 턴 `/compact`를 호출하지 않고 컨텍스트가 70~80%에 도달했을 때만 사용한다.
- **온디맨드 로딩.** `Project_document/`와 스킬 본문은 현재 작업과 직접 관련된 문서만 읽는다.
- **상태 인계.** 세션 전환 시 전체 대화 대신 `HANDOFF_CONTEXT.md` 또는 `ai-memory` 핸드오프(`memory_handoff_begin`)로 핵심 상태만 인계한다.
