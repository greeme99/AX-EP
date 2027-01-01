@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

REM ============================================================================
REM  AX-EP-Quit.bat
REM  AX-EP_Stop.bat + AX-EP_WSL_Stop.bat 통합 종료기 (WSL2 기반).
REM  WSL(Ubuntu) 내부에서 기동한 앱/API 전체(Platform API 7종 + Mother Rust 3종
REM  + 모듈 API + Web 10종)를 stop-wsl-all.sh 로 종료한다.
REM  Docker 인프라(Keycloak :8081, ax-postgres :15432)는 데이터 정본 보호를 위해
REM  기본 유지하며, 함께 종료하려면 --with-docker(둘 다) 또는 --with-keycloak,
REM  환경변수 AX_STOP_DOCKER=1 을 사용한다.
REM  기동: AX-EP_Loader.bat
REM ============================================================================

set "DISTRO=Ubuntu"
set "WSL_ROOT=/home/summm1/workspace/AX-EP"
set "STOP_SH=%WSL_ROOT%/stop-wsl-all.sh"
REM  Keycloak 데이터는 컨테이너 안에 있다. compose down 은 계정을 지우므로 docker stop 만 쓴다.

REM ── 플래그 해석 ─────────────────────────────────────────────────────────────
set "STOP_KC=0"
set "STOP_PG=0"
if /I "%~1"=="--with-keycloak" set "STOP_KC=1"
if /I "%~1"=="--with-docker" ( set "STOP_KC=1" & set "STOP_PG=1" )
if "%AX_STOP_DOCKER%"=="1" ( set "STOP_KC=1" & set "STOP_PG=1" )

echo ================================================================
echo   AX-EP Quit (WSL2 통합 종료)  -  %DATE% %TIME:~0,8%
echo ================================================================
echo.

REM ── 1. WSL 내부 앱/API 서비스 종료 ──────────────────────────────────────────
echo [1/3] WSL(%DISTRO%) 앱/API 서비스 종료 중...
wsl -d %DISTRO% -- env KEEP_INFRA=1 bash %STOP_SH%
echo   [OK] 앱/API 포트 정리 요청 완료
echo.

REM ── 2. Docker 인프라 처리 (기본 유지) ───────────────────────────────────────
echo [2/3] Docker 인프라 (Keycloak :8081, ax-postgres :15432) 처리...
if "%STOP_KC%"=="1" (
  wsl -d %DISTRO% -- bash -c "docker stop -t 30 ax-keycloak"
  echo   [OK] Keycloak 컨테이너 종료 완료
)
if "%STOP_PG%"=="1" (
  wsl -d %DISTRO% -- bash -c "docker stop ax-gateway ax-mqtt ax-redis ax-postgres"
  echo   [OK] ax-postgres, Redis, MQTT, Gateway 컨테이너 종료 완료
)
if "%STOP_KC%"=="0" if "%STOP_PG%"=="0" (
  echo   [INFO] Keycloak과 ax-postgres는 데이터 정본 보호를 위해 유지합니다.
  echo          함께 종료하려면: AX-EP-Quit.bat --with-docker ^(또는 --with-keycloak^)
)
echo.

REM ── 3. 종료 상태 확인 ───────────────────────────────────────────────────────
echo [3/3] 종료 상태 확인...
echo   --- 서비스 포트 상태 ^([ -- ] = 종료됨^) ---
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
echo   --- 인프라 ---
call :report "PostgreSQL " 15432
call :report "Keycloak   " 8081
call :report "Redis      " 16379
call :report "MQTT       " 1883
call :report "Gateway    " 8080
echo.

echo ================================================================
echo   AX-EP 종료 처리 완료 (위 포트 상태표에서 [ -- ] 확인)
echo   기본 유지 : PostgreSQL(15432), Keycloak(8081) - 데이터 정본 보호
echo   재기동    : AX-EP_Loader.bat
echo ================================================================
echo.
pause
exit /b 0

REM ============================================================================
REM  서브루틴
REM ============================================================================

:tcp_up
REM  %1 포트가 localhost에서 연결되면 errorlevel 0(실행 중), 아니면 1(종료됨)
powershell -NoProfile -Command "$c=New-Object Net.Sockets.TcpClient; $r=$c.BeginConnect('127.0.0.1',%~1,$null,$null); if($r.AsyncWaitHandle.WaitOne(600)){try{$c.EndConnect($r);$c.Close();exit 0}catch{exit 1}} else {$c.Close();exit 1}" >nul 2>&1
exit /b !errorlevel!

:report
set "R_NAME=%~1"
call :tcp_up %~2
if not errorlevel 1 (
  echo     [ ON ] !R_NAME! :%~2  ^(아직 실행 중^)
) else (
  echo     [ -- ] !R_NAME! :%~2
)
exit /b 0
