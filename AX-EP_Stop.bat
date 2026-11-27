@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

REM ============================================================================
REM  AX-Platform_Stop.bat
REM  AX-Platform_Start.bat으로 기동한 포털(3010), 업무 Web 9종, 백엔드 API 10종을
REM  역순으로 종료한다.
REM  Docker(Keycloak :8081, ax-postgres :15432)는 데이터 정본 보호를 위해 기본 유지.
REM  함께 종료하려면 --with-docker 또는 AX_STOP_DOCKER=1 사용.
REM ============================================================================

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "KC_DIR=%ROOT%\AX-Platform\platform\infra\keycloak"
set "DEV_DB_DIR=%ROOT%\AX-Platform\platform\infra\dev"
set "LOG_DIR=%ROOT%\.ax-ep-logs"
set "PID_FILE=%LOG_DIR%\ax-platform-pids.txt"

if /I "%~1"=="--with-keycloak" set "AX_STOP_KEYCLOAK=1"
if /I "%~1"=="--with-docker" (
  set "AX_STOP_KEYCLOAK=1"
  set "AX_STOP_POSTGRES=1"
)
if "%AX_STOP_DOCKER%"=="1" (
  set "AX_STOP_KEYCLOAK=1"
  set "AX_STOP_POSTGRES=1"
)

echo ================================================================
echo   AX-Platform Stop  -  %DATE% %TIME:~0,8%
echo ================================================================
echo.

REM ── 1. 기록된 PID 트리 종료 ────────────────────────────────────────────────
if exist "%PID_FILE%" (
  echo [1/3] 기록된 런처 PID 정리 중...
  for /f "usebackq delims=" %%P in ("%PID_FILE%") do (
    if not "%%P"=="" (
      taskkill /F /T /PID %%P >nul 2>&1
      if !errorlevel! equ 0 (
        echo   [OK] 종료 PID %%P
      )
    )
  )
  type nul > "%PID_FILE%"
) else (
  echo [1/3] PID 기록 파일 없음 - 포트 기준 정리로 진행
)
echo.

REM ── 2. 포트 기준 잔여 프로세스 정리 (프런트 역순 -> 백엔드 역순) ────────────
echo [2/3] 포트 기준 서버 정리 중...
for %%P in (3013 3012 3011 3010 5183 3009 3008 3007 3006 3004 3003 3002 3001 3000 8000 4130 4120 4110 4100 4090 4080 4070 4060 4050 4040 4030 4020 4010 4000) do (
  call :kill_port %%P
)
echo.

REM ── 3. Docker 인프라 처리 (기본 유지) ───────────────────────────────────────
echo [3/3] Docker 인프라 (Keycloak :8081, ax-postgres :15432) 처리...
if "%AX_STOP_KEYCLOAK%"=="1" (
  where docker >nul 2>&1
  if !errorlevel! equ 0 (
    pushd "%KC_DIR%"
    docker compose down
    popd
    echo   [OK] Keycloak 컨테이너 종료 완료
  )
)
if "%AX_STOP_POSTGRES%"=="1" (
  where docker >nul 2>&1
  if !errorlevel! equ 0 (
    pushd "%DEV_DB_DIR%"
    docker compose down
    popd
    echo   [OK] ax-postgres 컨테이너 종료 완료
  )
)
if not "%AX_STOP_KEYCLOAK%"=="1" if not "%AX_STOP_POSTGRES%"=="1" (
  echo   [INFO] Keycloak과 ax-postgres는 데이터 정본 보호를 위해 유지합니다.
  echo          함께 종료하려면: AX-Platform_Stop.bat --with-docker
)

echo.
echo ================================================================
echo   AX-Platform 전체 프런트엔드/백엔드 서버 종료 완료
echo ================================================================
echo.
exit /b 0

REM ============================================================================
REM  서브루틴
REM ============================================================================

:kill_port
set "K_PORT=%~1"
set "FOUND=0"
for /f "tokens=5" %%A in ('netstat -ano 2^>nul ^| findstr /R /C:":%K_PORT% .*LISTENING"') do (
  if not "%%A"=="0" (
    set "FOUND=1"
    taskkill /F /T /PID %%A >nul 2>&1
    if !errorlevel! equ 0 (
      echo   [OK] 포트 %K_PORT% 정리 완료 (PID %%A)
    ) else (
      echo   [WARN] 포트 %K_PORT% PID %%A 종료 실패 또는 이미 종료됨
    )
  )
)
if "%FOUND%"=="0" (
  echo   [--] 포트 %K_PORT% 실행 중 아님
)
exit /b 0
