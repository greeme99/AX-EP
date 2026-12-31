<#
.SYNOPSIS
    AX 통합 포털 - 전체 서버 일괄 구동 (Windows 네이티브)

.DESCRIPTION
    기존 start-all-servers.sh(macOS 전용)의 Windows 포팅 버전.
    변경점:
      - 하드코딩 경로 /Users/greeme/Claude/workspace  ->  스크립트 위치 기준 자동 산출
      - lsof -ti tcp:PORT                            ->  Get-NetTCPConnection
      - nohup ... &                                  ->  Start-Process -WindowStyle Hidden
      - source .venv/bin/activate                    ->  .venv\Scripts\Activate.ps1
      - open -a "Google Chrome"                      ->  Start-Process (기본 브라우저)

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1
    powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1 -NoBrowser
    powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1 -Only MES,PLM
#>

[CmdletBinding()]
param(
    [string]$Root,
    [switch]$NoBrowser,
    [string[]]$Only
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')

$LogDir = Join-Path $Root '.server-logs'
New-Item -ItemType Directory -Path $LogDir -Force | Out-Null

# ─────────────────────────────────────────────────────────────
# 서비스 정의 (포트 / 작업디렉터리 / 실행명령)
#   Kind = 'npm' | 'pnpm' | 'python-http' | 'uvicorn'
# ─────────────────────────────────────────────────────────────
$Services = @(
    @{ Name='EIS';    Port=3010; Dir='AX-EIS';                                 Kind='python-http' }
    @{ Name='MES';    Port=3000; Dir='AX-MES\mes-portal';                      Kind='npm';    Args=@('run','dev') }
    @{ Name='PLM';    Port=3001; Dir='AX-Platform\platform\apps\plm-web';      Kind='pnpm';   Args=@('run','dev') }
    @{ Name='WMS';    Port=3002; Dir='AX-Platform\platform\apps\wms-web';      Kind='pnpm';   Args=@('run','dev') }
    @{ Name='CRM';    Port=3003; Dir='AX-Platform\platform\apps\crm-web';      Kind='pnpm';   Args=@('run','dev') }
    @{ Name='QMS';    Port=3004; Dir='AX-Platform\platform\apps\qms-web';      Kind='pnpm';   Args=@('run','dev') }
    @{ Name='PPMRP';  Port=3006; Dir='AX-FPnMRP';                              Kind='npm';    Args=@('run','dev','--','-p','3006') }
    # pnpm 은 npm 과 달리 '--' 구분자가 필요 없다.
    # '--' 를 붙이면 next 가 그 뒤 인자를 프로젝트 디렉터리로 오인한다.
    @{ Name='RND';    Port=3007; Dir='AX-R&D\apps\web';                        Kind='pnpm';   Args=@('run','dev','-p','3007') }
    @{ Name='SCM';    Port=3009; Dir='AX-SCM\apps\web';                        Kind='pnpm';   Args=@('run','dev') }
    @{ Name='ERP';    Port=8000; Dir='AX-ERP\prototype';                       Kind='uvicorn' }
    @{ Name='ERP-WEB'; Port=5183; Dir='AX-ERP\prototype\frontend';             Kind='npm';    Args=@('run','dev') }
)

function Test-PortInUse {
    param([int]$Port)
    try   { return [bool](Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction Stop) }
    catch { return $false }
}

function Start-Service-Ax {
    param([hashtable]$Svc)

    $workDir = Join-Path $Root $Svc.Dir
    if (-not (Test-Path -LiteralPath $workDir)) {
        Write-Host ('  [SKIP] {0,-6} 디렉터리 없음: {1}' -f $Svc.Name, $Svc.Dir) -ForegroundColor DarkYellow
        return
    }

    $log = Join-Path $LogDir ($Svc.Name.ToLower() + '.log')
    $err = Join-Path $LogDir ($Svc.Name.ToLower() + '.err.log')

    switch ($Svc.Kind) {
        'python-http' {
            $exe  = 'py'
            $argv = @('-3','-m','http.server', "$($Svc.Port)")
        }
        'uvicorn' {
            # venv 안의 uvicorn.exe 를 직접 호출한다(Activate 불필요, 하드코딩 없음)
            $exe = Join-Path $workDir '.venv\Scripts\uvicorn.exe'
            if (-not (Test-Path -LiteralPath $exe)) {
                Write-Host ('  [SKIP] {0,-6} .venv 미생성 - setup-windows.ps1 먼저 실행' -f $Svc.Name) -ForegroundColor DarkYellow
                return
            }
            $argv = @('app.main:app','--host','127.0.0.1','--port',"$($Svc.Port)",'--reload')
        }
        default {
            # npm / pnpm : Windows 에서는 .cmd 셰임이므로 cmd /c 로 감싼다
            $exe  = 'cmd.exe'
            $argv = @('/c', $Svc.Kind) + $Svc.Args
        }
    }

    Start-Process -FilePath $exe -ArgumentList $argv `
                  -WorkingDirectory $workDir `
                  -RedirectStandardOutput $log -RedirectStandardError $err `
                  -WindowStyle Hidden | Out-Null

    Write-Host ('  [START] {0,-6} :{1}  ({2})' -f $Svc.Name, $Svc.Port, $Svc.Dir) -ForegroundColor Green
}

# ─────────────────────────────────────────────────────────────
# 실행
# ─────────────────────────────────────────────────────────────
Write-Host '================================================' -ForegroundColor Cyan
Write-Host ' AX 통합 포털 - 전체 서버 구동 (Windows)'          -ForegroundColor Cyan
Write-Host (" Root: $Root")                                    -ForegroundColor DarkGray
Write-Host '================================================' -ForegroundColor Cyan
Write-Host ''

$plan = $Services
if ($Only -and $Only.Count -gt 0) {
    $plan = $Services | Where-Object { $Only -contains $_.Name }
}

foreach ($svc in $plan) {
    if (Test-PortInUse -Port $svc.Port) {
        Write-Host ('  [SKIP]  {0,-6} :{1} 이미 실행 중' -f $svc.Name, $svc.Port) -ForegroundColor DarkGray
    }
    else {
        Start-Service-Ax -Svc $svc
    }
}

Write-Host ''
Write-Host ' 서버 준비 대기 중 (최대 60초)...' -ForegroundColor Yellow

# Next.js 최초 부팅은 느리므로 폴링으로 대기한다
$deadline = (Get-Date).AddSeconds(60)
do {
    Start-Sleep -Seconds 3
    $pending = @($plan | Where-Object { -not (Test-PortInUse -Port $_.Port) })
} while ($pending.Count -gt 0 -and (Get-Date) -lt $deadline)

Write-Host ''
Write-Host '================================================' -ForegroundColor Cyan
Write-Host ' 구동 결과'                                        -ForegroundColor Cyan
Write-Host '================================================' -ForegroundColor Cyan

$ready = New-Object System.Collections.Generic.List[string]
foreach ($svc in $plan) {
    $url = 'http://localhost:{0}' -f $svc.Port
    if (Test-PortInUse -Port $svc.Port) {
        Write-Host ('  [OK]      {0,-6} -> {1}' -f $svc.Name, $url) -ForegroundColor Green
        $ready.Add($url)
    }
    else {
        Write-Host ('  [PENDING] {0,-6} -> {1}  (로그: .server-logs\{2}.err.log)' -f $svc.Name, $url, $svc.Name.ToLower()) -ForegroundColor Yellow
    }
}

if (-not $NoBrowser -and $ready.Count -gt 0) {
    Write-Host ''
    Write-Host ' 브라우저로 열기...' -ForegroundColor Cyan
    foreach ($u in $ready) { Start-Process $u; Start-Sleep -Milliseconds 300 }
}

Write-Host ''
Write-Host (' 로그 위치: {0}' -f $LogDir) -ForegroundColor DarkGray
Write-Host ' 중지하려면: scripts-win\stop-all-servers.ps1' -ForegroundColor DarkGray
Write-Host ' 완료!' -ForegroundColor Cyan
