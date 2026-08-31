<#
.SYNOPSIS
    AX-Portal - 개발 환경 및 지침/하네스 복원 (Windows)

.DESCRIPTION
    restore_env.sh 의 Windows 이식본. harness_backup/ 에 패키징된 전역 설정을
    현재 사용자 프로필로 복원한다.

      harness_backup\global_claude  ->  %USERPROFILE%\.claude
      harness_backup\global_codex   ->  %USERPROFILE%\.codex
      harness_backup\global_gemini  ->  %USERPROFILE%\.gemini\config

    원본(.sh)과의 차이 — 안전장치를 추가했다:
      - 기존 설정이 있으면 덮어쓰기 전에 자동 백업한다 (.bak-yyyyMMdd-HHmmss)
      - -WhatIf 로 미리보기 가능
      - macOS 전용 바이너리는 저장소에서 제외되었으므로 복원 대상이 아니다
        (Codex CLI 본체는 각 PC 에서 재설치한다)

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts-win\restore_env.ps1 -WhatIf
    powershell -ExecutionPolicy Bypass -File scripts-win\restore_env.ps1
    powershell -ExecutionPolicy Bypass -File scripts-win\restore_env.ps1 -NoBackup
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$Root,
    [switch]$NoBackup
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root      = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')
$BackupDir = Join-Path $Root 'harness_backup'
$Stamp     = Get-Date -Format 'yyyyMMdd-HHmmss'

Write-Host '======================================================' -ForegroundColor Cyan
Write-Host '  AX-Portal 개발 환경 및 지침/하네스 복원 (Windows)'   -ForegroundColor Cyan
Write-Host '======================================================' -ForegroundColor Cyan
Write-Host ("  Root : $Root")            -ForegroundColor DarkGray
Write-Host ("  Home : $env:USERPROFILE") -ForegroundColor DarkGray

if (-not (Test-Path -LiteralPath $BackupDir)) {
    Write-Host ("오류: 백업 디렉터리를 찾을 수 없습니다 - " + $BackupDir) -ForegroundColor Red
    exit 1
}

# ─────────────────────────────────────────────────────────────
# 복원 헬퍼
#   Src 가 있으면 Dst 로 복사한다. Dst 에 기존 설정이 있으면 먼저 백업한다.
# ─────────────────────────────────────────────────────────────
function Restore-Harness {
    param(
        [string]$Label,
        [string]$Src,
        [string]$Dst
    )

    if (-not (Test-Path -LiteralPath $Src)) {
        Write-Host ("  [SKIP] {0} - 백업에 없음" -f $Label) -ForegroundColor DarkYellow
        return
    }

    $n = @(Get-ChildItem -LiteralPath $Src -Recurse -Force -File -ErrorAction SilentlyContinue).Count

    # 기존 설정 백업 (사용자의 현재 전역 설정을 날리지 않기 위한 안전장치)
    if ((Test-Path -LiteralPath $Dst) -and (-not $NoBackup)) {
        $bak = "{0}.bak-{1}" -f $Dst.TrimEnd('\'), $Stamp
        if ($PSCmdlet.ShouldProcess($Dst, "백업 -> $bak")) {
            Copy-Item -LiteralPath $Dst -Destination $bak -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host ("  [백업] {0} -> {1}" -f $Label, (Split-Path -Leaf $bak)) -ForegroundColor Yellow
        }
    }

    if ($PSCmdlet.ShouldProcess($Dst, "복원 ($n 파일)")) {
        New-Item -ItemType Directory -Path $Dst -Force | Out-Null
        Copy-Item -Path (Join-Path $Src '*') -Destination $Dst -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host ("  [ OK ] {0} -> {1}  ({2} 파일)" -f $Label, $Dst, $n) -ForegroundColor Green
    }
    else {
        Write-Host ("  [DRY ] {0} -> {1}  ({2} 파일)" -f $Label, $Dst, $n) -ForegroundColor DarkGray
    }
}

Write-Host ''
Write-Host '[1/4] Claude 전역 설정' -ForegroundColor White
Restore-Harness -Label 'Claude' `
                -Src (Join-Path $BackupDir 'global_claude') `
                -Dst (Join-Path $env:USERPROFILE '.claude')

Write-Host ''
Write-Host '[2/4] Codex 전역 설정' -ForegroundColor White
Restore-Harness -Label 'Codex' `
                -Src (Join-Path $BackupDir 'global_codex') `
                -Dst (Join-Path $env:USERPROFILE '.codex')

Write-Host ''
Write-Host '[3/4] Gemini 전역 설정' -ForegroundColor White
Restore-Harness -Label 'Gemini' `
                -Src (Join-Path $BackupDir 'global_gemini') `
                -Dst (Join-Path $env:USERPROFILE '.gemini\config')

Write-Host ''
Write-Host '[3.5/4] macOS 경로 교정' -ForegroundColor White

# 하네스 백업은 macOS 에서 만들어져 설정 파일에 /Users/<mac사용자>/... 경로가 박혀 있다.
# 복원 시점에 현재 Windows 사용자 프로필 경로로 바꿔준다.
# (예: known_marketplaces.json 의 installLocation)
$homeWin = $env:USERPROFILE
$targets = @(
    (Join-Path $homeWin '.claude\plugins\known_marketplaces.json'),
    (Join-Path $homeWin '.claude\plugins\installed_plugins.json')
)
$fixed = 0
foreach ($t in $targets) {
    if (-not (Test-Path -LiteralPath $t)) { continue }
    $raw = Get-Content -LiteralPath $t -Raw -Encoding UTF8
    if ($raw -notmatch '/Users/') { continue }
    if ($PSCmdlet.ShouldProcess($t, 'macOS 경로 -> Windows 경로 치환')) {
        # installLocation 값 '하나만' 통째로 치환한다.
        # 전체 '/' 치환은 절대 하지 않는다 — repo URL 까지 망가진다.
        # JSON 문자열이므로 역슬래시는 이스케이프(\\)해서 넣는다.
        $winEsc = $homeWin -replace '\\', '\\\\'
        $new = [regex]::Replace(
            $raw,
            '("installLocation"\s*:\s*")/Users/[^/"]+/\.claude([^"]*)(")',
            {
                param($m)
                $tail = $m.Groups[2].Value -replace '/', '\\\\'
                $m.Groups[1].Value + $winEsc + '\\\\.claude' + $tail + $m.Groups[3].Value
            }
        )
        [System.IO.File]::WriteAllText($t, $new, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host ('  [교정] ' + (Split-Path -Leaf $t)) -ForegroundColor Green
        $fixed++
    } else {
        Write-Host ('  [DRY ] ' + (Split-Path -Leaf $t) + ' 에 macOS 경로 존재') -ForegroundColor DarkGray
    }
}
if ($fixed -eq 0) { Write-Host '  [ OK ] 교정 대상 없음' -ForegroundColor DarkGray }

Write-Host ''
Write-Host '[4/4] 프로젝트 환경 점검' -ForegroundColor White

# Windows 에서는 chmod +x 가 불필요하다. 대신 툴체인과 다음 단계를 안내한다.
$missing = @()
foreach ($t in @('node','npm','git')) {
    if (-not (Get-Command $t -ErrorAction SilentlyContinue)) { $missing += $t }
}
if (-not (Get-Command 'py' -ErrorAction SilentlyContinue)) { $missing += 'py (Python launcher)' }

if ($missing.Count -eq 0) {
    Write-Host '  [ OK ] 필수 툴체인 확인 (node / npm / git / py)' -ForegroundColor Green
} else {
    Write-Host ('  [WARN] 미설치: ' + ($missing -join ', ')) -ForegroundColor Yellow
}

# macOS 전용 바이너리는 저장소에서 제외되어 있다 (GitHub 100MB 제한 + 플랫폼 불일치)
Write-Host '  [정보] Codex CLI 본체는 저장소에 포함되지 않는다. 각 PC 에서 재설치할 것.' -ForegroundColor DarkGray

Write-Host ''
Write-Host '======================================================' -ForegroundColor Cyan
Write-Host '  복원 완료' -ForegroundColor Cyan
Write-Host '======================================================' -ForegroundColor Cyan
Write-Host ''
Write-Host '  다음 단계:' -ForegroundColor White
Write-Host '    1) 의존성 설치 : powershell -ExecutionPolicy Bypass -File scripts-win\setup-windows.ps1' -ForegroundColor DarkGray
Write-Host '    2) 환경 검증   : powershell -ExecutionPolicy Bypass -File scripts-win\verify-windows.ps1' -ForegroundColor DarkGray
Write-Host '    3) 서버 기동   : powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1' -ForegroundColor DarkGray
if (-not $NoBackup) {
    Write-Host ''
    Write-Host ('  기존 설정이 있었다면 *.bak-' + $Stamp + ' 로 백업되어 있다.') -ForegroundColor DarkGray
}
exit 0
