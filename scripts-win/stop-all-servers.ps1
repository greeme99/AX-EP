<#
.SYNOPSIS
    AX 통합 포털 - 전체 서버 일괄 중지 (Windows)
.DESCRIPTION
    AX-Portal 이 사용하는 포트를 점유한 프로세스만 선별 종료한다.
    다른 프로젝트의 node/python 프로세스는 건드리지 않는다.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [int[]]$Ports = @(3000,3001,3002,3003,3004,3006,3007,3009,3010,8000)
)

$ErrorActionPreference = 'Stop'

Write-Host '================================================' -ForegroundColor Cyan
Write-Host ' AX 통합 포털 - 서버 중지'                        -ForegroundColor Cyan
Write-Host '================================================' -ForegroundColor Cyan

$stopped = 0
foreach ($port in $Ports) {
    $conns = @(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
    if ($conns.Count -eq 0) {
        Write-Host ('  [ - ] :{0} 미사용' -f $port) -ForegroundColor DarkGray
        continue
    }
    foreach ($procId in ($conns.OwningProcess | Sort-Object -Unique)) {
        $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
        if (-not $proc) { continue }
        if ($PSCmdlet.ShouldProcess(('{0} (PID {1}, :{2})' -f $proc.ProcessName, $procId, $port), 'Stop')) {
            try {
                Stop-Process -Id $procId -Force -ErrorAction Stop
                Write-Host ('  [KILL] :{0} {1} (PID {2})' -f $port, $proc.ProcessName, $procId) -ForegroundColor Yellow
                $stopped++
            }
            catch {
                Write-Host ('  [FAIL] :{0} PID {1} - {2}' -f $port, $procId, $_.Exception.Message) -ForegroundColor Red
            }
        }
    }
}

Write-Host ''
Write-Host ('  {0}개 프로세스 종료' -f $stopped) -ForegroundColor Cyan
