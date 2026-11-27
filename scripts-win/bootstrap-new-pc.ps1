# 새 32GB Windows PC에서 AX-EP 클론, Google Drive 복원, Rust/Node/Python 환경 구성을 반자동화한다.
[CmdletBinding()]
param(
    [string]$WorkspaceRoot = "$env:USERPROFILE\Downloads\Workspace",
    [string]$GDriveMigrationDir = "G:\내 드라이브\AX-EP_PC_Migration_20261127",
    [switch]$SkipToolchain,
    [switch]$SkipRust,
    [switch]$SkipClone,
    [switch]$SkipGDriveRestore,
    [switch]$SkipSetup,
    [switch]$SkipRustTest,
    [switch]$IncludeLarge,
    [switch]$StartServers
)

$ErrorActionPreference = 'Stop'
$env:COREPACK_ENABLE_DOWNLOAD_PROMPT = '0'
$env:CARGO_BUILD_JOBS = '4'

function Write-Step {
    param([string]$Title)
    Write-Host ""
    Write-Host ("=" * 68) -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host ("=" * 68) -ForegroundColor Cyan
}

function Test-Tool {
    param([string]$Name)
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

Write-Step "1. Git 전역 설정 및 32GB PC WSL2/Rust 메모리 최적화"
git config --global core.filemode false
git config --global core.autocrlf false
git config --global core.longpaths true
git config --global core.quotepath false
git config --global init.defaultBranch main
Write-Host "  [ OK ] Git 전역 옵션 적용 완료 (filemode=false, autocrlf=false, longpaths=true)" -ForegroundColor Green

$wslCfg = Join-Path $env:USERPROFILE ".wslconfig"
if (-not (Test-Path -LiteralPath $wslCfg)) {
    @"
[wsl2]
memory=8GB
processors=6
swap=4GB
autoMemoryReclaim=gradual
"@ | Set-Content -LiteralPath $wslCfg -Encoding UTF8
    Write-Host "  [ OK ] 32GB RAM 기준 .wslconfig 생성 완료 ($wslCfg)" -ForegroundColor Green
} else {
    Write-Host "  [SKIP] 기존 .wslconfig 유지 ($wslCfg)" -ForegroundColor DarkYellow
}

Write-Step "2. 필수 툴체인 · Rust · AI CLI 점검"
if (-not $SkipToolchain) {
    $wingetPairs = @(
        @{ Cmd = 'git'; Id = 'Git.Git' },
        @{ Cmd = 'gh'; Id = 'GitHub.cli' },
        @{ Cmd = 'node'; Id = 'OpenJS.NodeJS.LTS' },
        @{ Cmd = 'python'; Id = 'Python.Python.3.12' },
        @{ Cmd = 'docker'; Id = 'Docker.DockerDesktop' }
    )
    foreach ($item in $wingetPairs) {
        if (-not (Test-Tool $item.Cmd)) {
            Write-Host "  [INSTALL] $($item.Cmd) -> winget install $($item.Id)" -ForegroundColor Yellow
            winget install --id $item.Id -e --accept-package-agreements --accept-source-agreements
        } else {
            Write-Host "  [ OK ] $($item.Cmd) 설치됨" -ForegroundColor Green
        }
    }
    if (-not $SkipRust -and -not (Test-Tool 'cargo')) {
        Write-Host "  [INSTALL] MSVC Build Tools + Rustup 설치 시도" -ForegroundColor Yellow
        winget install --id Microsoft.VisualStudio.2022.BuildTools -e --override "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
        winget install --id Rustlang.Rustup -e
    } elseif (Test-Tool 'cargo') {
        Write-Host "  [ OK ] rustc / cargo 설치됨 ($((rustc --version | Select-Object -First 1)))" -ForegroundColor Green
    }
}

foreach ($cli in @('agy', 'codex', 'claude', 'pnpm')) {
    if (Test-Tool $cli) {
        Write-Host "  [ OK ] $cli 사용 가능" -ForegroundColor Green
    } else {
        Write-Host "  [WARN] $cli 미설치 — ORCA-ORCHESTRATION-GUIDE.md 참고하여 설치 필요" -ForegroundColor DarkYellow
    }
}

$RepoDir = Join-Path $WorkspaceRoot "AX-EP"
Write-Step "3. 구버전 백업 및 최신 GitHub Clean Clone (--recurse-submodules)"
New-Item -ItemType Directory -Force -Path $WorkspaceRoot | Out-Null

if (-not $SkipClone) {
    if (Test-Path -LiteralPath $RepoDir) {
        $stamp = Get-Date -Format "yyyyMMddHHmm"
        $backup = "${RepoDir}_legacy_backup_${stamp}"
        Write-Host "  [BACKUP] 기존 폴더 이동: $RepoDir -> $backup" -ForegroundColor Yellow
        Rename-Item -LiteralPath $RepoDir -NewName (Split-Path -Leaf $backup)
    }
    Push-Location $WorkspaceRoot
    try {
        git clone --recurse-submodules https://github.com/greeme99/AX-EP.git AX-EP
        Set-Location $RepoDir
        git submodule foreach --recursive "git checkout main 2>/dev/null || true"
    } finally {
        Pop-Location
    }
    Write-Host "  [ OK ] Clean Clone 및 15개 서브모듈 체크아웃 완료" -ForegroundColor Green
} else {
    Write-Host "  [SKIP] -SkipClone 지정됨" -ForegroundColor DarkYellow
}

Write-Step "4. Google Drive 미업로드 파일(.env, 로컬 DB 등) 복원"
$restoreScript = Join-Path $GDriveMigrationDir "restore-from-gdrive.ps1"
if (-not $SkipGDriveRestore -and (Test-Path -LiteralPath $restoreScript)) {
    $argsList = @('-ExecutionPolicy', 'Bypass', '-File', $restoreScript, '-TargetRoot', $RepoDir)
    if ($IncludeLarge) { $argsList += '-IncludeLarge' }
    & powershell @argsList
} else {
    Write-Host "  [SKIP] Google Drive 복원 건너뜀 (경로 확인: $restoreScript)" -ForegroundColor DarkYellow
}

Write-Step "5. Windows 네이티브 Node/Prisma/Python 구성 (setup-windows.ps1)"
if (-not $SkipSetup -and (Test-Path -LiteralPath $RepoDir)) {
    & powershell -ExecutionPolicy Bypass -File (Join-Path $RepoDir "scripts-win\setup-windows.ps1") -Root $RepoDir
    & powershell -ExecutionPolicy Bypass -File (Join-Path $RepoDir "scripts-win\verify-windows.ps1") -Root $RepoDir
}

Write-Step "6. 4대 Rust 마이크로서비스(AX-IMP/AMP/HRP/FPnMRP) 빌드 및 테스트"
if (-not $SkipRustTest -and (Test-Tool 'cargo')) {
    foreach ($svc in @('ax-imp', 'ax-amp', 'ax-hrp', 'ax-fpnmrp')) {
        $manifest = Join-Path $RepoDir "AX-Platform\services\$svc\Cargo.toml"
        if (Test-Path -LiteralPath $manifest) {
            Write-Host "  [TEST] cargo test ($svc)" -ForegroundColor White
            cargo test --manifest-path $manifest
        }
    }
} else {
    Write-Host "  [SKIP] Rust 테스트 건너뜀" -ForegroundColor DarkYellow
}

if ($StartServers -and (Test-Path -LiteralPath $RepoDir)) {
    Write-Step "7. 핵심 서버 기동 (32GB 권장 선별 세트)"
    & powershell -ExecutionPolicy Bypass -File (Join-Path $RepoDir "scripts-win\start-all-servers.ps1") -Root $RepoDir -Only EP,FPnMRP,MES,ERP,EIS -NoBrowser
}

Write-Step "부트스트랩 완료 — 다음 작업"
Write-Host "  1) Orca 에서 $RepoDir 워크스페이스 열기" -ForegroundColor White
Write-Host "  2) Orca 탭에 agy (오케스트레이터), codex (Rust), claude (도메인) 연결" -ForegroundColor White
Write-Host "  3) 상세 운영 규칙은 $RepoDir\ORCA-ORCHESTRATION-GUIDE.md 참고" -ForegroundColor White
