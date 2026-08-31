param([int]$TimeoutSec = 30)

# AX-Portal - service HTTP healthcheck
# LISTEN alone is not enough; confirm the server actually answers HTTP.
# 3xx/4xx still means "the server responded", so treat those as OK.

$svc = [ordered]@{
    'MES'   = 3000; 'PLM' = 3001; 'WMS' = 3002; 'CRM' = 3003; 'QMS' = 3004
    'PPMRP' = 3006; 'RND' = 3007; 'SCM' = 3009; 'EIS' = 3010; 'ERP' = 8000
}

Write-Host '================================================' -ForegroundColor Cyan
Write-Host ' AX-Portal service healthcheck' -ForegroundColor Cyan
Write-Host '================================================' -ForegroundColor Cyan

$ok = 0
$ng = 0
foreach ($name in $svc.Keys) {
    $port = $svc[$name]
    $url  = 'http://localhost:{0}' -f $port
    try {
        $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec $TimeoutSec
        Write-Host ('  [ OK ] {0,-6} :{1}  HTTP {2}' -f $name, $port, $r.StatusCode) -ForegroundColor Green
        $ok++
    }
    catch {
        $code = $null
        if ($_.Exception.Response) { $code = $_.Exception.Response.StatusCode.value__ }
        if ($code) {
            Write-Host ('  [ OK ] {0,-6} :{1}  HTTP {2} (server responded)' -f $name, $port, $code) -ForegroundColor Green
            $ok++
        }
        else {
            Write-Host ('  [FAIL] {0,-6} :{1}  {2}' -f $name, $port, $_.Exception.Message) -ForegroundColor Red
            $ng++
        }
    }
}

Write-Host ''
Write-Host ('  OK {0} / FAIL {1}' -f $ok, $ng) -ForegroundColor Cyan
exit $ng
