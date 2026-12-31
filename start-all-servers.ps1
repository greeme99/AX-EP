# AX 전체 시스템 일괄 구동 스크립트 (Windows / PowerShell)
# macOS 판(start-all-servers.sh)과 동일한 서비스/포트 구성을 사용한다.
# 워크스페이스 경로는 스크립트 위치에서 자동으로 잡는다 (하드코딩 없음).

param(
  # 구동만 하고 브라우저는 열지 않는다 (검증/자동화용).
  [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'

# AX-Portal 은 AX-EP 를 가리키는 정션이다. 정션 표기로 실행하면 프로젝트 경로가
# AX-Portal\... 로 잡히는데 pnpm 심링크는 AX-EP\... 를 가리켜, Next.js Turbopack 이
# next 패키지를 "프로젝트 바깥"으로 보고 거부한다. 항상 정규 경로로 맞춘다.
$WS = $PSScriptRoot
$wsItem = Get-Item -LiteralPath $WS -Force
if ($wsItem.LinkType -in @('Junction', 'SymbolicLink')) {
  $resolved = @($wsItem.Target)[0]
  if ($resolved) { $WS = $resolved }
}
$LOG_DIR = Join-Path $WS '.server-logs'
New-Item -ItemType Directory -Force -Path $LOG_DIR | Out-Null

Write-Host "================================================"
Write-Host " AX 통합 포털 — 전체 서버 구동 (Windows)"
Write-Host "================================================"
Write-Host " 워크스페이스: $WS"
Write-Host ""

function Test-PortInUse([int]$Port) {
  $null -ne (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
}

# 하나의 서비스를 백그라운드로 띄운다. 로그는 $LOG_DIR\<Log>.log 로 남는다.
function Start-Service-Entry {
  param(
    [string]$Name, [int]$Port, [string]$WorkDir,
    [string]$Exe, [string[]]$ExeArgs, [string]$Log
  )

  if (Test-PortInUse $Port) {
    Write-Host "[SKIP] $Name 이미 실행 중 ($Port)"
    return
  }
  $full = Join-Path $WS $WorkDir
  if (-not (Test-Path $full)) {
    Write-Host "[FAIL] $Name — 경로 없음: $WorkDir"
    return
  }

  Write-Host "[START] $Name ($Port)..."
  $p = Start-Process -FilePath $Exe -ArgumentList $ExeArgs `
        -WorkingDirectory $full -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $LOG_DIR "$Log.log") `
        -RedirectStandardError  (Join-Path $LOG_DIR "$Log.err.log")
  Write-Host "  PID: $($p.Id)"
}

$npm = 'npm.cmd'

# 1. All-in-One 포털 (3010) — python static
Start-Service-Entry -Name 'All-in-One 포털' -Port 3010 -WorkDir 'AX-EIS' `
  -Exe 'python' -ExeArgs @('-m','http.server','3010') -Log 'eis'

# 2. MES 포털 (3000)
Start-Service-Entry -Name 'MES 포털' -Port 3000 -WorkDir 'AX-MES\mes-portal' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'mes'

# 3. PLM 워크벤치 (3001)
Start-Service-Entry -Name 'PLM 워크벤치' -Port 3001 -WorkDir 'AX-Platform\platform\apps\plm-web' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'plm'

# 4. WMS 워크벤치 (3002)
Start-Service-Entry -Name 'WMS 워크벤치' -Port 3002 -WorkDir 'AX-Platform\platform\apps\wms-web' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'wms'

# 5. CRM 워크벤치 (3003)
Start-Service-Entry -Name 'CRM 워크벤치' -Port 3003 -WorkDir 'AX-Platform\platform\apps\crm-web' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'crm'

# 6. QMS 워크벤치 (3004)
Start-Service-Entry -Name 'QMS 워크벤치' -Port 3004 -WorkDir 'AX-Platform\platform\apps\qms-web' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'qms'

# 7. PP/MRP (3006)
Start-Service-Entry -Name 'PP/MRP' -Port 3006 -WorkDir 'AX-FPnMRP' `
  -Exe $npm -ExeArgs @('run','dev','--','-p','3006') -Log 'ppmrp'

# 8. R&D Web (3007)
Start-Service-Entry -Name 'R&D Web' -Port 3007 -WorkDir 'AX-R&D\apps\web' `
  -Exe $npm -ExeArgs @('run','dev','--','-p','3007') -Log 'rnd'

# 9. SCM Web (3009) — 포트는 package.json에 고정
Start-Service-Entry -Name 'SCM Web' -Port 3009 -WorkDir 'AX-SCM\apps\web' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'scm'

# 10. ERP FastAPI (8000) — venv의 uvicorn을 직접 실행
$erpUvicorn = Join-Path $WS 'AX-ERP\prototype\.venv\Scripts\uvicorn.exe'
if (Test-Path $erpUvicorn) {
  Start-Service-Entry -Name 'ERP (FastAPI)' -Port 8000 -WorkDir 'AX-ERP\prototype' `
    -Exe $erpUvicorn -ExeArgs @('app.main:app','--host','127.0.0.1','--port','8000') -Log 'erp'
} else {
  Write-Host "[FAIL] ERP — venv 없음. 먼저 실행: python -m venv .venv; .\.venv\Scripts\pip install -r requirements.txt"
}

# 11. ERP Web (5183) — Vite dev server
Start-Service-Entry -Name 'ERP-WEB' -Port 5183 -WorkDir 'AX-ERP\prototype\frontend' `
  -Exe $npm -ExeArgs @('run','dev') -Log 'erp-web'

Write-Host ""
Write-Host "================================================"
Write-Host " 서버 준비 대기 중 (최대 60초)..."
Write-Host "================================================"

$services = @(
  @{ Name='MES';        Port=3000 }, @{ Name='PLM';        Port=3001 }
  @{ Name='WMS';        Port=3002 }, @{ Name='CRM';        Port=3003 }
  @{ Name='QMS';        Port=3004 }, @{ Name='PP/MRP';     Port=3006 }
  @{ Name='R&D';        Port=3007 }, @{ Name='SCM';        Port=3009 }
  @{ Name='All-in-One'; Port=3010 }, @{ Name='ERP';        Port=8000 }
  @{ Name='ERP-WEB';    Port=5183 }
)

# 전부 뜨거나 60초가 지날 때까지 대기 (첫 Next.js 컴파일이 느리다)
$deadline = (Get-Date).AddSeconds(60)
while ((Get-Date) -lt $deadline) {
  if (-not ($services | Where-Object { -not (Test-PortInUse $_.Port) })) { break }
  Start-Sleep -Seconds 3
}

Write-Host ""
Write-Host "================================================"
Write-Host " 구동 결과"
Write-Host "================================================"

$readyUrls = @()
foreach ($s in $services) {
  $url = "http://localhost:$($s.Port)"
  if (Test-PortInUse $s.Port) {
    Write-Host "  [OK]   $($s.Name) -> $url"
    $readyUrls += $url
  } else {
    Write-Host "  [WAIT] $($s.Name) -> 아직 시작 중... ($url)  로그: $LOG_DIR"
  }
}

if (-not $NoBrowser) {
  Write-Host ""
  Write-Host "================================================"
  Write-Host " 브라우저로 열기..."
  Write-Host "================================================"
  foreach ($url in $readyUrls) {
    Start-Process $url
    Start-Sleep -Milliseconds 300
  }
}

Write-Host ""
Write-Host "로그 위치: $LOG_DIR"
Write-Host "종료하려면: .\stop-all-servers.ps1"
Write-Host "완료!"
