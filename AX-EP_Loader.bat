@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

REM ============================================================================
REM  AX-EP_Loader.bat
REM  AX-EP_Start.bat + AX-EP_WSL_Start.bat 통합 로더 (WSL2 기반).
REM  Docker Desktop 자동 기동 -> WSL(Ubuntu) 내부에서 전체 서비스 일괄 구동
REM  (Platform API 7종 + Mother Rust API 3종 + 모듈 API + Web 10종)
REM  -> Keycloak SSO 동기화 -> 포트 상태 점검 -> Chrome으로 포털(:3010) 오픈.
REM  실제 서버 기동은 WSL의 wsl-launch.sh -> start-wsl-all.sh 가 담당한다.
REM  종료: AX-EP_WSL_Stop.bat
REM ============================================================================

set "DISTRO=Ubuntu"
set "WSL_ROOT=/home/summm1/workspace/AX-EP"
set "UNC_ROOT=\\wsl.localhost\%DISTRO%\home\summm1\workspace\AX-EP"
set "LAUNCH=%WSL_ROOT%/wsl-launch.sh"
set "PORTAL_URL=http://localhost:3010"
set "ACCOUNT=greeme / (.env.dev 참조)"

REM ── Keycloak SSO 동기화용 (.env.dev dev 기본값) ─────────────────────────────
set "KEYCLOAK_BASE=http://localhost:8081"
set "KEYCLOAK_REALM=ax-enterprise"
set "KEYCLOAK_ADMIN=admin"
for /f "usebackq tokens=1,* delims==" %%a in (`findstr /b "KEYCLOAK_ADMIN_PASSWORD=" "%UNC_ROOT%\AX-Platform\platform\.env.dev"`) do set "%%a=%%b"
set "SSO_PS1=%UNC_ROOT%\AX-Platform\platform\infra\keycloak\sync-sso-local.ps1"
set "SSO_LOG=%UNC_ROOT%\.server-logs\sso-sync.log"

echo ================================================================
echo   AX-EP Loader (WSL2 통합)  -  %DATE% %TIME:~0,8%
echo ================================================================
echo.

REM ── 1. Docker 엔진(PostgreSQL :15432 / Keycloak :8081) 준비 ─────────────────
echo [1/5] Docker 엔진 확인 중...
wsl -d %DISTRO% -- bash -c "docker info >/dev/null 2>&1"
if not errorlevel 1 (
  echo   [OK] Docker 엔진 이미 활성화
  goto :docker_ready
)
echo   [*] Docker Desktop 자동 기동 시도 중...
if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
  start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
) else (
  echo   [WARN] Docker Desktop 실행 파일을 찾지 못했습니다 - 수동 실행이 필요할 수 있습니다.
)
echo   [*] Docker 데몬 준비 대기 [최대 60초]...
for /l %%I in (1,1,30) do (
  wsl -d %DISTRO% -- bash -c "docker info >/dev/null 2>&1"
  if not errorlevel 1 goto :docker_ready
  timeout /t 2 /nobreak >nul
)
echo   [WARN] Docker 준비 시간 초과 - DB/Keycloak 없이 앱 서버 기동을 계속 진행합니다.
:docker_ready
echo.

REM ── 2. WSL 내부 전체 서비스 일괄 기동 ───────────────────────────────────────
echo [2/5] WSL(%DISTRO%) 내부 전체 서비스 기동 중...
echo   (이미 떠 있는 서비스는 자동으로 재사용/건너뜀, 로그는 WSL의 .server-logs)
echo   (Mother Rust API는 최초 실행 시 cargo 빌드로 기동이 지연될 수 있습니다)
wsl -d %DISTRO% -- bash %LAUNCH%
echo   [OK] 기동 스크립트 실행 완료
echo.

REM ── 3. Keycloak SSO 동기화 (Windows PowerShell -> Keycloak admin REST) ───────
echo [3/5] Keycloak SSO 동기화 중...
if exist "%SSO_PS1%" (
  where powershell >nul 2>&1
  if not errorlevel 1 (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%SSO_PS1%" > "%SSO_LOG%" 2>&1
    if not errorlevel 1 (
      echo   [OK] SSO 클라이언트/스코프/RBAC 동기화 완료
    ) else (
      echo   [WARN] SSO 동기화 일부 실패 - 로그: %SSO_LOG%
    )
  ) else (
    echo   [WARN] powershell 미발견 - SSO 동기화 건너뜀
  )
) else (
  echo   [WARN] sync-sso-local.ps1 미발견 - SSO 동기화 건너뜀
)
echo.

REM ── 4. 포털 준비 대기 + 전체 포트 상태 점검 ─────────────────────────────────
echo [4/5] 서비스 준비 상태 확인 중...
set "PORTAL_OK=0"
for /l %%I in (1,1,30) do (
  call :tcp_up 3010
  if not errorlevel 1 (
    set "PORTAL_OK=1"
    goto :portal_ready
  )
  timeout /t 1 /nobreak >nul
)
:portal_ready
if "!PORTAL_OK!"=="1" (
  echo   [OK] Portal :3010 준비됨
) else (
  echo   [FAIL] Portal :3010 응답 없음 - 로그 확인 후 다시 시도하세요.
)
echo.
echo   --- 서비스 포트 상태 ---
call :report "PostgreSQL " 15432
call :report "Keycloak   " 8081
call :report "Redis      " 16379
call :report "MQTT       " 1883
call :report "Gateway    " 8080
call :report "MDM  API   " 4010
call :report "ERP  API   " 4020
call :report "WMS  API   " 4030
call :report "PLM  API   " 4040
call :report "Archive API" 4050
call :report "CRM  API   " 4060
call :report "QMS  API   " 4070
call :report "AX-IMP API " 4110
call :report "AX-AMP API " 4120
call :report "AX-HRP API " 4130
call :report "FPnMRP API " 4140
call :report "MES  API   " 4000
call :report "R&D  API   " 4080
call :report "SCM  API   " 4090
call :report "EIS  API   " 4100
call :report "EHS  API   " 4150
call :report "EHS Ingest " 4151
call :report "ERP  Proto " 8000
call :report "Portal     " 3010
call :report "MES  Web   " 3000
call :report "PLM  Web   " 3001
call :report "WMS  Web   " 3002
call :report "CRM  Web   " 3003
call :report "QMS  Web   " 3004
call :report "PPMRP Web  " 3006
call :report "R&D  Web   " 3007
call :report "PM   Web   " 3005
call :report "EIS  Web   " 3008
call :report "SCM  Web   " 3009
call :report "EHS  Web   " 3014
call :report "ERP  Web   " 5184
echo.

REM ── 5. Chrome 오픈 ──────────────────────────────────────────────────────────
echo [5/5] 브라우저 오픈...
if "!PORTAL_OK!"=="1" (
  call :open_chrome "%PORTAL_URL%"
) else (
  echo   [SKIP] Portal 미기동 - 브라우저를 열지 않습니다.
)
echo.

echo ================================================================
echo   Portal URL : %PORTAL_URL%
echo   Web 12종   : MES(3000) PLM(3001) WMS(3002) CRM(3003) QMS(3004)
echo                PP/MRP(3006) R^&D(3007) PM(3005) EIS(3008) SCM(3009) EHS(3014) ERP(5184)
echo   PlatformAPI: MDM(4010) ERP(4020) WMS(4030) PLM(4040)
echo                Archive(4050) CRM(4060) QMS(4070)
echo   MotherRust : AX-IMP(4110) AX-AMP(4120) AX-HRP(4130) FPnMRP(4140)
echo   모듈 API   : MES(4000) R^&D(4080) SCM(4090) EIS(4100) EHS(4150) ERP-proto(8000)
REM [guard] cmd chcp 65001 UTF-8 line-offset bug: the line after the next one lost its first bytes.
echo   인프라     : PostgreSQL(15432) Keycloak(8081) + SSO 동기화
                                rem
echo   계정       : %ACCOUNT%
echo   로그 경로  : %UNC_ROOT%\.server-logs
echo   종료       : AX-EP_WSL_Stop.bat
echo   참고       : 이 창을 닫아도 WSL 내부 서버는 계속 실행됩니다.
echo ================================================================
echo.
pause
exit /b 0

REM ============================================================================
REM  서브루틴
REM ============================================================================

:tcp_up
REM  %1 포트가 localhost에서 연결되면 errorlevel 0, 아니면 1
powershell -NoProfile -Command "$c=New-Object Net.Sockets.TcpClient; $r=$c.BeginConnect('127.0.0.1',%~1,$null,$null); if($r.AsyncWaitHandle.WaitOne(600)){try{$c.EndConnect($r);$c.Close();exit 0}catch{exit 1}} else {$c.Close();exit 1}" >nul 2>&1
exit /b !errorlevel!

:report
set "R_NAME=%~1"
call :tcp_up %~2
if not errorlevel 1 (
  echo     [ OK ] !R_NAME! :%~2
) else (
  echo     [ -- ] !R_NAME! :%~2  ^(미응답^)
)
exit /b 0

:open_chrome
set "TARGET_URL=%~1"
set "CHROME_EXE="
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" set "CHROME_EXE=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
if not defined CHROME_EXE if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" set "CHROME_EXE=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"
if not defined CHROME_EXE if exist "%LocalAppData%\Google\Chrome\Application\chrome.exe" set "CHROME_EXE=%LocalAppData%\Google\Chrome\Application\chrome.exe"
if defined CHROME_EXE (
  start "" "%CHROME_EXE%" --new-window "%TARGET_URL%"
  echo   [OK] Chrome 실행: %TARGET_URL%
) else (
  start "" "%TARGET_URL%"
  echo   [WARN] Chrome 미발견 - 기본 브라우저로 열었습니다: %TARGET_URL%
)
exit /b 0
