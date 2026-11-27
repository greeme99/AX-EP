<#
.SYNOPSIS
    AX-Portal - 신규 clone 재현성 검증
.DESCRIPTION
    임시 폴더에 clone 하여 12개 서브모듈이 실제로 채워지는지 확인한다.
    "다른 PC 에서 이어받기" 가 정말 되는지를 검증하는 것이 목적이다.
#>
param([string]$Work = (Join-Path $env:TEMP 'ax-clone-test'))

$ErrorActionPreference = 'Continue'

if (Test-Path -LiteralPath $Work) {
    $empty = Join-Path $env:TEMP ('axwipe_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $empty -Force | Out-Null
    & robocopy $empty $Work /MIR /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
    Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host '============================================================' -ForegroundColor Cyan
Write-Host '  AX-Portal 신규 clone 재현성 검증' -ForegroundColor Cyan
Write-Host '============================================================' -ForegroundColor Cyan

& git clone --recurse-submodules -q https://github.com/greeme99/AX-Portal.git $Work 2>&1 |
    ForEach-Object { Write-Host ('  ' + $_) -ForegroundColor DarkGray }

$mods = @('AX-CRM','AX-EIS','AX-ERP','AX-MES','AX-PLM','AX-FPnMRP',
          'AX-Platform','AX-QMS','AX-R&D','AX-SCM','AX-WMS','Project_document')

Write-Host ''
$fail = 0
foreach ($m in $mods) {
    $d = Join-Path $Work $m
    $n = 0
    if (Test-Path -LiteralPath $d) {
        $n = @(Get-ChildItem -LiteralPath $d -Force -ErrorAction SilentlyContinue).Count
    }
    if ($n -gt 1) {
        Write-Host ('  [ OK ] {0,-18} 항목 {1}' -f $m, $n) -ForegroundColor Green
    } else {
        Write-Host ('  [FAIL] {0,-18} 비어 있음' -f $m) -ForegroundColor Red
        $fail++
    }
}

Write-Host ''
Write-Host '============================================================' -ForegroundColor Cyan
if ($fail -eq 0) {
    Write-Host '  재현성 검증 통과 - 다른 PC 에서 clone 만으로 복원 가능' -ForegroundColor Green
} else {
    Write-Host ('  실패 {0}건 - 해당 서브모듈의 원격/커밋 확인 필요' -f $fail) -ForegroundColor Red
}
Write-Host '============================================================' -ForegroundColor Cyan
Write-Host ('  검증 위치: ' + $Work) -ForegroundColor DarkGray
exit $fail
