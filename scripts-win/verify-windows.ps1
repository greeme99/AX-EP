<#
.SYNOPSIS
    AX-Portal - Windows 이행 검증
.DESCRIPTION
    darwin 네이티브 잔재가 남아 있는지, Windows 바이너리가 제대로 깔렸는지 확인한다.
#>
[CmdletBinding()]
param([string]$Root)

$ErrorActionPreference = 'Continue'
if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')

$fail = 0

Write-Host '============================================================' -ForegroundColor Cyan
Write-Host '  AX-Portal Windows 이행 검증' -ForegroundColor Cyan
Write-Host '============================================================' -ForegroundColor Cyan

# 1) darwin 네이티브 잔재
Write-Host ''
Write-Host '[1] darwin 네이티브 잔재 검사' -ForegroundColor White
# harness_backup/ 은 macOS 전역 환경의 '의도된 백업'이므로 darwin 바이너리가 있는 게 정상이다.
$darwin = @(Get-ChildItem -LiteralPath $Root -Recurse -Force -ErrorAction SilentlyContinue |
    Where-Object {
        # 실제 네이티브 산출물 패턴만 본다.
        # (tzdata 의 Australia/Darwin 같은 무관한 이름이 걸리지 않도록 -darwin- 형태로 한정)
        ($_.Name -match 'darwin-(arm64|x64)' -or $_.Extension -eq '.dylib') -and
        ($_.FullName -notmatch '\\harness_backup\\')
    } |
    Select-Object -First 20)
if ($darwin.Count -gt 0) {
    Write-Host ('    [FAIL] darwin 잔재 {0}건 (상위 20)' -f $darwin.Count) -ForegroundColor Red
    foreach ($d in $darwin) { Write-Host ('       ' + $d.FullName.Substring($Root.Length+1)) -ForegroundColor Red }
    $fail++
} else {
    Write-Host '    [ OK ] darwin 네이티브 잔재 없음' -ForegroundColor Green
}

# 2) macOS 잔재 파일
Write-Host ''
Write-Host '[2] macOS 잔재 파일 검사' -ForegroundColor White
$ds = @(Get-ChildItem -LiteralPath $Root -Recurse -Force -Filter '.DS_Store' -ErrorAction SilentlyContinue)
$mx = Test-Path -LiteralPath (Join-Path $Root '__MACOSX')
if ($ds.Count -gt 0 -or $mx) {
    Write-Host ('    [FAIL] .DS_Store {0}건 / __MACOSX 존재={1}' -f $ds.Count, $mx) -ForegroundColor Red
    $fail++
} else {
    Write-Host '    [ OK ] .DS_Store / __MACOSX 없음' -ForegroundColor Green
}

# 3) Windows 네이티브 바이너리 존재 확인
Write-Host ''
Write-Host '[3] Windows 네이티브 바이너리 확인' -ForegroundColor White
$expect = @(
    @{ Label='PP_MRP tailwind oxide'; Path='AX-PP_MRP\node_modules\@tailwindcss\oxide-win32-x64-msvc' }
    @{ Label='PP_MRP lightningcss';   Path='AX-PP_MRP\node_modules\lightningcss-win32-x64-msvc' }
    @{ Label='PP_MRP prisma engine';  Path='AX-PP_MRP\node_modules\.prisma\client\query_engine-windows.dll.node' }
    @{ Label='MES api prisma engine'; Path='AX-MES\api\node_modules\.prisma\client\query_engine-windows.dll.node' }
)
foreach ($e in $expect) {
    $p = Join-Path $Root $e.Path
    if (Test-Path -LiteralPath $p) { Write-Host ('    [ OK ] ' + $e.Label) -ForegroundColor Green }
    else { Write-Host ('    [FAIL] ' + $e.Label + ' 없음') -ForegroundColor Red; $fail++ }
}

# 4) node_modules 설치 여부
Write-Host ''
Write-Host '[4] 워크스페이스 설치 상태' -ForegroundColor White
$ws = @(
    'AX-Platform\platform','AX-SCM','AX-R&D','AX-MES\mes-portal',
    'AX-MES\api','AX-PP_MRP','AX-ERP\prototype\frontend'
)
foreach ($w in $ws) {
    $p = Join-Path $Root ($w + '\node_modules')
    if (Test-Path -LiteralPath $p) { Write-Host ('    [ OK ] ' + $w) -ForegroundColor Green }
    else { Write-Host ('    [FAIL] ' + $w + ' node_modules 없음') -ForegroundColor Red; $fail++ }
}

# 5) Python venv (Windows 구조: Scripts\)
Write-Host ''
Write-Host '[5] Python 가상환경 확인' -ForegroundColor White
foreach ($v in @('AX-ERP\prototype','AX-SCM\scm-portal')) {
    $p = Join-Path $Root ($v + '\.venv\Scripts\python.exe')
    if (Test-Path -LiteralPath $p) { Write-Host ('    [ OK ] ' + $v) -ForegroundColor Green }
    else { Write-Host ('    [WARN] ' + $v + ' .venv 미생성 (setup-windows.ps1 필요)') -ForegroundColor Yellow }
}

# 6) Git 설정
Write-Host ''
Write-Host '[6] Git 설정 확인' -ForegroundColor White
Push-Location $Root
foreach ($kv in @(@('core.filemode','false'), @('core.autocrlf','false'), @('core.longpaths','true'))) {
    $actual = (& git config --get $kv[0])
    if ($actual -eq $kv[1]) { Write-Host ('    [ OK ] {0} = {1}' -f $kv[0], $actual) -ForegroundColor Green }
    else { Write-Host ('    [FAIL] {0} = {1} (기대: {2})' -f $kv[0], $actual, $kv[1]) -ForegroundColor Red; $fail++ }
}
if (Test-Path -LiteralPath (Join-Path $Root '.gitattributes')) { Write-Host '    [ OK ] .gitattributes 존재' -ForegroundColor Green }
else { Write-Host '    [FAIL] .gitattributes 없음' -ForegroundColor Red; $fail++ }
Pop-Location

Write-Host ''
Write-Host '============================================================' -ForegroundColor Cyan
if ($fail -eq 0) { Write-Host '  검증 통과 - 개발 재개 가능' -ForegroundColor Green }
else            { Write-Host ('  실패 {0}건 - 위 항목 확인 필요' -f $fail) -ForegroundColor Red }
Write-Host '============================================================' -ForegroundColor Cyan
exit $fail
