# Hand-off & Migration Checklist

## 1차: macOS 핸드오프 패키징 (2026-08-06)

- [x] Claude Global/Project 지침 및 하네스 설정 조사 및 수집
- [x] Codex Global/Project 지침 및 하네스 설정 조사 및 수집
- [x] 개발 컨텍스트 및 E2E 모듈 상태 문서 (`HANDOFF_CONTEXT.md`) 작성
- [x] 세션 핸드오프 정보 (`SESSION_HANDOFF.md`) 작성
- [x] 타 PC 복원용 자동화 스크립트 (`restore_env.sh`) 생성
- [x] `.gitignore` 점검 및 Git remote 연동
- [x] Git commit 수행
- [~] 아카이브 압축(`AX-Portal_Handoff.zip`) — 생성했으나 **GitHub 100MB 제한 초과로 push 불가**.
      2차 작업에서 이력에서 제거하고 clone 기반 절차로 대체했다.

## 2차: Windows 이행 (2026-08-31)

### 환경 이행
- [x] Git 설정 교정 (`core.filemode=false` — 약 200개 파일 오탐 제거)
- [x] `.gitattributes` 신규 — 저장소 LF 고정, `.ps1`/`.bat` 만 CRLF
- [x] macOS 산출물 제거 (`.DS_Store` 340여개, `__MACOSX`, node_modules·venv 55개 트리)
- [x] Node 런타임 재구성 — darwin-arm64 → win32-x64 네이티브 교체 (7개 워크스페이스)
- [x] Python 런타임 재구성 — macOS pyenv 3.12.3 → Windows Python 3.12.10 (venv 2개)
- [x] Windows 스크립트 작성 (`scripts-win/` 10종)
- [x] 서버 기동 검증 — 10/10 HTTP 200

### 저장소 정비
- [x] 미커밋 작업 커밋 (12개 모듈)
- [x] 원격 없던 7개 모듈 Private 저장소 생성 및 push
- [x] `AX-R&D` origin 오설정 교정 (`AX-ERP.git` → `AX-RnD`)
- [x] 구 `AX-PLM`(Public, 내용은 R&D 스캐폴드) 개명·Private 전환·Pages 비활성화
- [x] `.gitmodules` 신규 작성 (12개 모듈)
- [x] 자격증명 노출 제거 — 타 프로젝트 세션로그 내 Google API 키 (이력 rewrite)
- [x] GitHub 100MB 초과 파일 제거 — handoff zip, macOS Codex 바이너리
- [x] AX-MES 병합 (충돌 18건) 및 Windows clone 불가 원인(파일명 콜론) 해결
- [x] 신규 clone 재현성 검증 — 12/12

### Windows 정본화
- [x] `restore_env.ps1` 작성 — 하네스 복원 (기존 설정 자동 백업)
- [x] `init-agents.ps1` / `init-codex.ps1` 이식
- [x] `HANDOFF_CONTEXT.md` / `README.md` Windows 절차 정본화
- [x] `.sh` 스크립트는 WSL·Docker·CI 용으로 보존

## 잔여 조치 (사용자)

- [ ] Google API 키 재발급 (이력에서는 제거했으나 여러 PC 에 평문 복사 이력)
- [ ] `AX-Platform/platform/infra/keycloak/seed-temp-credentials.sh` 임시 비밀번호 환경변수 분리
- [ ] `LongPathsEnabled=1` 설정 (관리자 권한, 재부팅 필요)
- [ ] `_pre-rewrite-backup.bundle` (776MB) 삭제
