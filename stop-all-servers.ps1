# start-all-servers.ps1 로 띄운 서버를 포트 기준으로 종료한다.
$ports = 3000,3001,3002,3003,3004,3006,3007,3009,3010,8000
foreach ($p in $ports) {
  $conns = Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue
  if (-not $conns) { Write-Host "[SKIP] $p — 실행 중 아님"; continue }
  foreach ($pid_ in ($conns.OwningProcess | Select-Object -Unique)) {
    Stop-Process -Id $pid_ -Force -ErrorAction SilentlyContinue
    Write-Host "[STOP] 포트 $p (PID $pid_)"
  }
}
