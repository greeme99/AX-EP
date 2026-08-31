# purge-mac-artifacts.ps1
# macOS(darwin-arm64)에서 복사된 플랫폼 종속 산출물을 제거한다.
# 대상: node_modules, .venv, .venv-codex, .next, __pycache__, .pytest_cache
# 260자 경로 제한(MAX_PATH) 우회를 위해 robocopy /MIR 기법을 사용한다.
#
# 사용법: powershell -ExecutionPolicy Bypass -File scripts-win\purge-mac-artifacts.ps1
#         (미리보기) 위 명령 뒤에 -WhatIf 추가

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$Root
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')

# robocopy 로 비운 뒤 삭제 - 긴 경로에서도 동작하는 안전한 방법
function Remove-DeepDirectory {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $empty = Join-Path $env:TEMP ('axpurge_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $empty -Force | Out-Null
    try {
        & robocopy $empty $Path /MIR /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    }
    finally {
        Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
    }
    return (-not (Test-Path -LiteralPath $Path))
}

Write-Host '=====================================================' -ForegroundColor Cyan
Write-Host '  AX-Portal : macOS 산출물 제거 (Windows 이행)' -ForegroundColor Cyan
Write-Host "  Root: $Root" -ForegroundColor DarkGray
Write-Host '=====================================================' -ForegroundColor Cyan

$targets = @('node_modules', '.venv', '.venv-codex', '.next', '__pycache__', '.pytest_cache')
$found = New-Object System.Collections.Generic.List[string]

# 상위 대상 내부는 재수집하지 않는다 (중첩 node_modules 중복 방지)
Get-ChildItem -LiteralPath $Root -Directory -Recurse -Force -ErrorAction SilentlyContinue |
    Sort-Object { $_.FullName.Length } |
    ForEach-Object {
        $full = $_.FullName
        if ($full -match '\\\.git\\') { return }
        if ($targets -notcontains $_.Name) { return }
        foreach ($f in $found) { if ($full.StartsWith($f + '\')) { return } }
        $found.Add($full)
    }

Write-Host ''
Write-Host ('제거 대상 {0}건' -f $found.Count) -ForegroundColor Yellow
Write-Host ''

$removed = 0
$failed = New-Object System.Collections.Generic.List[string]
foreach ($f in $found) {
    $rel = $f.Substring($Root.Length + 1)
    if ($PSCmdlet.ShouldProcess($f, 'Remove')) {
        if (Remove-DeepDirectory -Path $f) {
            $removed++
            Write-Host ('  [OK]   ' + $rel) -ForegroundColor Green
        }
        else {
            $failed.Add($f)
            Write-Host ('  [FAIL] ' + $rel) -ForegroundColor Red
        }
    }
    else {
        Write-Host ('  [DRY]  ' + $rel) -ForegroundColor DarkGray
    }
}

Write-Host ''
Write-Host '=====================================================' -ForegroundColor Cyan
Write-Host ('  완료: {0}건 제거 / {1}건 실패' -f $removed, $failed.Count) -ForegroundColor Cyan
Write-Host '=====================================================' -ForegroundColor Cyan
if ($failed.Count -gt 0) {
    Write-Host '실패 항목(수동 확인 필요):' -ForegroundColor Red
    foreach ($x in $failed) { Write-Host ('  ' + $x) -ForegroundColor Red }
    exit 1
}
exit 0
