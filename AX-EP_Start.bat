@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

REM ============================================================================
REM  AX-Platform_Start.bat
REM  AX-Platform 인프라(PostgreSQL 15432 + Keycloak 8081), 백엔드 API 7종,
REM  형제 모듈 필수 API(ERP/R&D/SCM), 포털(3010) 및 전체 업무 Web 9종을 기동하고
REM  Chrome 브라우저에서 AX Platform All-in-One 포털(http://localhost:3010)을 연다.
REM ============================================================================

set "ROOT=%~dp0"
pushd "%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "PLATFORM=%ROOT%\AX-Platform\platform"
set "APPS=%PLATFORM%\apps"
set "KC_DIR=%PLATFORM%\infra\keycloak"
set "DEV_DB_DIR=%PLATFORM%\infra\dev"
set "PORTAL_DIR=%APPS%\all-in-one-portal"
set "MOTHER_SERVICES=%ROOT%\AX-Platform\services"
set "LOG_DIR=%ROOT%\.ax-ep-logs"
set "PID_FILE=%LOG_DIR%\ax-platform-pids.txt"

if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
type nul > "%PID_FILE%"

REM ── 기본 환경변수 (.env.dev 로드 후 ax-postgres 15432 적용) ────────────────
set "PG_HOST=127.0.0.1"
set "PG_PORT=15432"
set "POSTGRES_USER=greeme"
set "POSTGRES_PASSWORD=moon4606"
set "POSTGRES_DB=axedp"
set "AX_DEV_USER=greeme"
set "AX_DEV_PASSWORD=moon4606"
set "KEYCLOAK_BASE=http://localhost:8081"

if exist "%PLATFORM%\.env.dev" (
  for /f "usebackq tokens=1,* delims==" %%A in ("%PLATFORM%\.env.dev") do (
    set "K=%%A"
    set "V=%%B"
    if not "!K!"=="" if not "!K:~0,1!"=="#" (
      if /I not "!K!"=="PG_PORT" if /I not "!K!"=="POSTGRES_PORT" (
        set "!K!=!V!"
      )
    )
  )
)

set "OIDC_ISSUER=%KEYCLOAK_BASE%/realms/ax-enterprise"

echo ================================================================
echo   AX-Platform Start  -  %DATE% %TIME:~0,8%
echo ================================================================
echo.

REM ── 1. Docker 인프라 (ax-postgres :15432, Keycloak :8081) ──────────────────
echo [1/5] Docker 인프라 (PostgreSQL :%PG_PORT%, Keycloak :8081) 확인 중...
set "DB_AVAILABLE=0"
set "KC_AVAILABLE=0"

where docker >nul 2>&1
if !errorlevel! neq 0 (
  echo   [WARN] docker 명령을 찾을 수 없습니다. DB/Keycloak 없이 앱 서버를 계속 기동합니다.
  goto :after_docker_infra
)

docker info >nul 2>&1
if !errorlevel! neq 0 (
  if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
    echo   [*] Docker Desktop 실행 시도 중...
    start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
    echo   [*] Docker 데몬 초기화 대기 [최대 20초]...
    for /l %%I in (1,1,10) do (
      docker info >nul 2>&1
      if !errorlevel! equ 0 (
        echo   [OK] Docker 데몬 활성화 확인
      ) else (
        ping -n 3 127.0.0.1 >nul
      )
    )
  )
)

docker info >nul 2>&1
if !errorlevel! neq 0 (
  echo   [WARN] Docker Desktop이 실행 중이 아닙니다. DB/Keycloak 컨테이너 기동을 건너뜁니다.
  goto :after_docker_infra
)

call :is_port_up %PG_PORT%
if !errorlevel! equ 0 (
  echo   [OK] ax-postgres :%PG_PORT% 이미 실행 중
  set "DB_AVAILABLE=1"
) else (
  echo   [*] ax-postgres :%PG_PORT% 컨테이너 기동 중...
  pushd "%DEV_DB_DIR%"
  docker compose up -d > "%LOG_DIR%\ax-platform-postgres.log" 2>&1
  popd
  call :wait_port "ax-postgres" %PG_PORT% 15
  if !errorlevel! equ 0 set "DB_AVAILABLE=1"
)

call :is_port_up 8081
if !errorlevel! equ 0 (
  echo   [OK] Keycloak :8081 이미 실행 중
  set "KC_AVAILABLE=1"
) else (
  echo   [*] Keycloak :8081 컨테이너 기동 중...
  pushd "%KC_DIR%"
  docker compose up -d > "%LOG_DIR%\ax-platform-keycloak.log" 2>&1
  popd
  call :wait_port "Keycloak" 8081 25
  if !errorlevel! equ 0 set "KC_AVAILABLE=1"
)

if "!KC_AVAILABLE!"=="1" (
  where powershell >nul 2>&1
  if !errorlevel! equ 0 (
    echo   [*] Keycloak SSO 클라이언트 및 권한 동기화 중...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%KC_DIR%\sync-sso-local.ps1" > "%LOG_DIR%\ax-platform-sso-sync.log" 2>&1
    if !errorlevel! equ 0 (
      echo   [OK] Keycloak SSO 클라이언트 동기화 완료
    ) else (
      echo   [WARN] Keycloak SSO 동기화 일부 실패 - 로그 확인: %LOG_DIR%\ax-platform-sso-sync.log
    )
  )
)

:after_docker_infra
echo.

REM ── 2. AX-Platform 백엔드 API 7종 (4010~4070) ───────────────────────────────
echo [2/5] AX-Platform 백엔드 API 7종 기동 중...
if "!DB_AVAILABLE!"=="1" (
  call :start_backend "mdm"     4010 "mdm"     "oidc"
  call :start_backend "erp"     4020 "erp"     "dual"
  call :start_backend "wms"     4030 "wms"     "dual"
  call :start_backend "plm"     4040 "plm"     "dual"
  call :start_backend "archive" 4050 "archive" "oidc"
  call :start_backend "crm"     4060 "crm"     "dual"
  call :start_backend "qms"     4070 "qms"     "dual"
) else (
  echo   [SKIP] PostgreSQL :%PG_PORT% 미기동 - DB 필수 백엔드 API [4010~4070] 기동을 건너뜁니다.
  echo   [INFO] Docker Desktop 실행 후 다시 기동하면 백엔드 API가 정상 동작합니다.
)
echo.

REM ── 2.5 Mother Rust API (AX-IMP 4110, AX-AMP 4120, AX-HRP 4130) ───────────
echo [2.5/5] Mother Rust API 3종 기동 중...
if "!DB_AVAILABLE!"=="1" (
  call :start_mother_rust "ax-imp" 4110
  call :start_mother_rust "ax-amp" 4120
  call :start_mother_rust "ax-hrp" 4130
) else (
  echo   [SKIP] PostgreSQL :%PG_PORT% 미기동 - Mother Rust API 기동을 건너뜁니다.
)
echo.

REM ── 3. 형제 모듈 백엔드 API (MES 4000, ERP 8000, RnD 4080, SCM 4090) ───────
echo [3/5] 업무 모듈 연동 API (MES 4000, ERP 8000, R^&D 4080, SCM 4090) 기동 중...
call :start_mes_api
call :start_erp_api
call :start_rnd_api
call :start_scm_api
echo.

REM ── 4. 프런트엔드 전체 9종 + Portal(3010) ───────────────────────────────────
echo [4/5] 포털(3010) 및 업무 Web 9종 기동 중...
call :start_portal 3010 "%PORTAL_DIR%"
call :start_mes_web
call :start_web "plm-web"   3001 "%APPS%\plm-web"              "npm run dev -- --webpack"
call :start_web "wms-web"   3002 "%APPS%\wms-web"              "npm run dev -- --webpack"
call :start_web "crm-web"   3003 "%APPS%\crm-web"              "npm run dev -- --webpack"
call :start_web "qms-web"   3004 "%APPS%\qms-web"              "npm run dev -- --webpack"
call :start_web "ppmrp-web" 3006 "%ROOT%\AX-FPnMRP"            "npm run dev -- -p 3006"
call :start_web "rnd-web"   3007 "%ROOT%\AX-R&D\apps\web"      "npm run dev -- -p 3007 --webpack"
call :start_eis_web 3008 "%ROOT%\AX-EIS"
call :start_web "scm-web"   3009 "%ROOT%\AX-SCM\apps\web"      "npm run dev -- --webpack"
call :start_web "erp-web"   5183 "%ROOT%\AX-ERP\prototype\frontend" "npm run dev"
echo.

REM ── 5. 기동 상태 확인 및 Chrome 오픈 ────────────────────────────────────────
echo [5/5] 서비스 준비 상태 확인 중...
call :wait_port "Portal" 3010 10
if !errorlevel! equ 0 (
  echo   [OK] Portal :3010 준비됨 - 브라우저 즉시 오픈
  call :open_chrome "http://localhost:3010"
) else (
  echo   [FAIL] Portal :3010 미기동 - 브라우저를 열지 않습니다. 로그: %LOG_DIR%\ax-platform-portal.log
)

if "!DB_AVAILABLE!"=="1" (
  call :wait_port "AX-IMP API" 4110 8
  call :wait_port "AX-AMP API" 4120 8
  call :wait_port "AX-HRP API" 4130 8
  call :wait_port "MDM API"   4010 8
  call :wait_port "ERP API"   4020 8
  call :wait_port "WMS API"   4030 8
  call :wait_port "PLM API"   4040 8
  call :wait_port "Archive"   4050 8
  call :wait_port "CRM API"   4060 8
  call :wait_port "QMS API"   4070 8
) else (
  echo   [INFO] 백엔드 API [4010~4070]는 DB 미기동 상태이므로 대기를 건너뛰었습니다.
)

call :wait_port "MES Web"   3000 8
call :wait_port "PLM Web"   3001 8
call :wait_port "WMS Web"   3002 8
call :wait_port "CRM Web"   3003 8
call :wait_port "QMS Web"   3004 8
call :wait_port "PPMRP Web" 3006 8
call :wait_port "RnD Web"   3007 8
call :wait_port "EIS Web"   3008 8
call :wait_port "SCM Web"   3009 8
call :wait_port "ERP Backend" 8000 8
call :wait_port "ERP Web"   5183 8
echo.
echo ================================================================
echo   Portal URL : http://localhost:3010
echo   Web 9종    : MES(3000) PLM(3001) WMS(3002) CRM(3003) QMS(3004)
echo                PP/MRP(3006) R^&D(3007) SCM(3009) ERP(5183)
echo   PlatformAPI: MDM(4010) ERP(4020) WMS(4030) PLM(4040)
echo                Archive(4050) CRM(4060) QMS(4070)
echo   인프라     : PostgreSQL(%PG_PORT%) Keycloak(8081)
echo   계정       : %AX_DEV_USER% / %AX_DEV_PASSWORD%
echo   로그 경로  : %LOG_DIR%
echo   종료       : AX-Platform_Stop.bat
echo   참고       : 이 창을 닫아도 서버는 백그라운드에서 계속 실행됩니다.
echo ================================================================
echo.
pause
exit /b 0

REM ============================================================================
REM  서브루틴
REM ============================================================================

:is_port_up
netstat -ano 2>nul | findstr /R /C:":%~1 .*LISTENING" >nul 2>&1
exit /b !errorlevel!

:wait_port
set "W_NAME=%~1"
set "W_PORT=%~2"
set "W_SECS=%~3"
for /l %%I in (1,1,%W_SECS%) do (
  call :is_port_up %W_PORT%
  if !errorlevel! equ 0 (
    echo   [OK] %W_NAME% :%W_PORT% 준비됨
    exit /b 0
  )
  ping -n 2 127.0.0.1 >nul
)
echo   [FAIL] %W_NAME% :%W_PORT% 응답 없음 (로그 확인: %LOG_DIR%)
exit /b 1

:start_backend
setlocal
set "B_APP=%~1"
set "B_PORT=%~2"
set "B_SCHEMA=%~3"
set "B_AUTH=%~4"
set "B_DIR=%APPS%\%B_APP%"
set "B_LOG=%LOG_DIR%\ax-platform-%B_APP%.log"

call :is_port_up %B_PORT%
if !errorlevel! equ 0 (
  echo   [OK] %B_APP% :%B_PORT% 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%B_DIR%" (
  echo   [FAIL] %B_APP% 경로 없음: %B_DIR%
  endlocal
  exit /b 1
)

set "PORT=%B_PORT%"
set "AUTH_MODE=%B_AUTH%"
set "AX_OIDC_ISSUER=%OIDC_ISSUER%"
set "DATABASE_URL=postgresql://%POSTGRES_USER%:%POSTGRES_PASSWORD%@%PG_HOST%:%PG_PORT%/%POSTGRES_DB%?schema=%B_SCHEMA%"
set "ARCHIVE_URL=http://127.0.0.1:4050/api/v1/internal/events/archive"
if /I "%B_APP%"=="erp" set EVENT_RELAY_MAP={"com.ax.erp.shipment-instruction.issued.v1":"http://127.0.0.1:4030/api/v1/internal/events/erp-shipment-instruction-issued","com.ax.erp.sales-order.confirmed.v1":"http://127.0.0.1:4060/api/v1/internal/events","com.ax.erp.invoice.issued.v1":"http://127.0.0.1:4060/api/v1/internal/events"}
if /I "%B_APP%"=="wms" (
  set "OUTBOX_TRANSPORT=http"
  set "OUTBOX_HTTP_GOODS_ISSUE_URL=http://127.0.0.1:4020/api/v1/internal/events/wms-goods-issue"
)
if /I "%B_APP%"=="plm" (
  set "OUTBOX_TRANSPORT=http"
  set "OUTBOX_HTTP_REVISION_RELEASED_URL=http://127.0.0.1:4000/api/internal/events/plm-revision-released"
)

if exist "%B_DIR%\dist\main.js" (
  call :spawn_bg "%B_APP%" "%B_DIR%" "node dist/main.js" "%B_LOG%"
) else (
  call :spawn_bg "%B_APP%" "%B_DIR%" "npm run start:dev" "%B_LOG%"
)
echo   [*] %B_APP% :%B_PORT% 기동 시작
endlocal
exit /b 0

:start_mother_rust
set "MR_APP=%~1"
set "MR_PORT=%~2"
set "MR_DIR=%MOTHER_SERVICES%\%MR_APP%"
set "MR_LOG=%LOG_DIR%\%MR_APP%.log"
call :is_port_up %MR_PORT%
if !errorlevel! equ 0 (
  echo   [OK] %MR_APP% :%MR_PORT% 이미 실행 중
  exit /b 0
)
if not exist "%MR_DIR%\Cargo.toml" (
  echo   [WARN] %MR_APP% Cargo.toml 없음 - 기동 건너뜀
  exit /b 0
)
where cargo >nul 2>&1
if !errorlevel! neq 0 (
  echo   [WARN] cargo 명령을 찾을 수 없습니다 - %MR_APP% 기동 건너뜀
  exit /b 0
)
set "DATABASE_URL=postgresql://%POSTGRES_USER%:%POSTGRES_PASSWORD%@127.0.0.1:%PG_PORT%/%POSTGRES_DB%"
set "KEYCLOAK_ISSUER=%OIDC_ISSUER%"
call :spawn_bg "%MR_APP%" "%MR_DIR%" "cargo run" "%MR_LOG%"
echo   [*] %MR_APP% :%MR_PORT% 기동 요청
exit /b 0

:start_mes_api
setlocal
set "MA_DIR=%ROOT%\AX-MES\api"
set "MA_LOG=%LOG_DIR%\ax-platform-mes-api.log"
call :is_port_up 4000
if !errorlevel! equ 0 (
  echo   [OK] MES API :4000 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%MA_DIR%\node_modules" (
  echo   [WARN] MES API :4000 건너뜀 - node_modules 없음
  endlocal
  exit /b 0
)
set "PORT=4000"
set "AUTH_MODE=dual"
set "DATABASE_URL=postgresql://%POSTGRES_USER%:%POSTGRES_PASSWORD%@%PG_HOST%:%PG_PORT%/mes_db"
set EVENT_RELAY_MAP={"com.ax.mes.production-result.recorded.v1":["http://127.0.0.1:3006/api/internal/events/mes-production-result","http://127.0.0.1:4070/api/v1/internal/events/mes-production-result"]}
if exist "%MA_DIR%\dist\src\main.js" (
  call :spawn_bg "mes-api" "%MA_DIR%" "node dist/src/main.js" "%MA_LOG%"
) else (
  call :spawn_bg "mes-api" "%MA_DIR%" "npm run start:dev" "%MA_LOG%"
)
echo   [*] MES API :4000 기동 시작
endlocal
exit /b 0

:start_erp_api
setlocal
set "E_DIR=%ROOT%\AX-ERP\prototype"
set "E_LOG=%LOG_DIR%\ax-platform-erp-prototype-api.log"
call :is_port_up 8000
if !errorlevel! equ 0 (
  echo   [OK] ERP Prototype API :8000 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%E_DIR%" (
  endlocal
  exit /b 0
)
set "OIDC_ISSUER=%OIDC_ISSUER%"
set "OIDC_ALLOWED_AZP=ax-erp-web"
if exist "%E_DIR%\.venv\Scripts\python.exe" (
  call :spawn_bg "erp-prototype-api" "%E_DIR%" ".venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000" "%E_LOG%"
  echo   [*] ERP Prototype API :8000 기동 시작
) else (
  where python >nul 2>&1
  if !errorlevel! equ 0 (
    call :spawn_bg "erp-prototype-api" "%E_DIR%" "python -m uvicorn app.main:app --host 127.0.0.1 --port 8000" "%E_LOG%"
    echo   [*] ERP Prototype API :8000 기동 시작 - system python
  ) else (
    echo   [WARN] ERP Prototype API :8000 건너뜀 - Python 미발견
  )
)
endlocal
exit /b 0

:start_rnd_api
setlocal
set "R_DIR=%ROOT%\AX-R&D\apps\api"
set "R_LOG=%LOG_DIR%\ax-platform-rnd-api.log"
call :is_port_up 4080
if !errorlevel! equ 0 (
  echo   [OK] R^&D API :4080 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%R_DIR%\node_modules" (
  echo   [WARN] R^&D API :4080 건너뜀 - node_modules 없음
  endlocal
  exit /b 0
)
set "OIDC_ISSUER=%OIDC_ISSUER%"
set "OIDC_ALLOWED_AZP=ax-rnd-web"
if exist "%R_DIR%\dist\main.js" (
  call :spawn_bg "rnd-api" "%R_DIR%" "node dist/main.js" "%R_LOG%"
) else (
  call :spawn_bg "rnd-api" "%R_DIR%" "npm run build && node dist/main.js" "%R_LOG%"
)
echo   [*] R^&D API :4080 기동 시작
endlocal
exit /b 0

:start_scm_api
setlocal
set "S_DIR=%ROOT%\AX-SCM\apps\api"
set "S_LOG=%LOG_DIR%\ax-platform-scm-api.log"
call :is_port_up 4090
if !errorlevel! equ 0 (
  echo   [OK] SCM API :4090 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%S_DIR%\node_modules" (
  echo   [WARN] SCM API :4090 건너뜀 - node_modules 없음
  endlocal
  exit /b 0
)
call :spawn_bg "scm-api" "%S_DIR%" "npm run start:dev" "%S_LOG%"
echo   [*] SCM API :4090 기동 시작
endlocal
exit /b 0

:start_mes_web
setlocal
set "M_DIR=%ROOT%\AX-MES\mes-portal"
set "M_LOG=%LOG_DIR%\ax-platform-mes-web.log"
call :is_port_up 3000
if !errorlevel! equ 0 (
  echo   [OK] mes-web :3000 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%M_DIR%" (
  echo   [FAIL] mes-web 경로 없음: %M_DIR%
  endlocal
  exit /b 1
)
set "NEXT_PUBLIC_DEMO_MODE=true"
if exist "%M_DIR%\.next" rmdir /s /q "%M_DIR%\.next" 2>nul
call :spawn_bg "mes-web" "%M_DIR%" "npm run dev" "%M_LOG%"
echo   [*] mes-web :3000 기동 시작
endlocal
exit /b 0

:start_web
setlocal
set "F_APP=%~1"
set "F_PORT=%~2"
set "F_DIR=%~3"
set "F_CMD=%~4"
set "F_LOG=%LOG_DIR%\ax-platform-%F_APP%.log"

call :is_port_up %F_PORT%
if !errorlevel! equ 0 (
  echo   [OK] %F_APP% :%F_PORT% 이미 실행 중 - 재사용
  endlocal
  exit /b 0
)
if not exist "%F_DIR%" (
  echo   [FAIL] %F_APP% 경로 없음: %F_DIR%
  endlocal
  exit /b 1
)

call :spawn_bg "%F_APP%" "%F_DIR%" "%F_CMD%" "%F_LOG%"
echo   [*] %F_APP% :%F_PORT% 기동 시작
endlocal
exit /b 0

:start_eis_web
set "E_PORT=%~1"
set "E_DIR=%~2"
set "E_LOG=%LOG_DIR%\ax-platform-eis-web.log"
call :is_port_up %E_PORT%
if !errorlevel! equ 0 (
  echo   [OK] EIS Web :%E_PORT% 이미 실행 중 - 재사용
  exit /b 0
)
if not exist "%E_DIR%" (
  echo   [WARN] EIS Web 경로 없음: %E_DIR%
  exit /b 0
)
where python >nul 2>&1
if !errorlevel! equ 0 (
  call :spawn_bg "eis-web" "%E_DIR%" "python -m http.server %E_PORT% --bind 127.0.0.1" "%E_LOG%"
  echo   [*] EIS Web :%E_PORT% 기동 시작
  exit /b 0
)
echo   [WARN] EIS Web :%E_PORT% 건너뜀 - Python 미발견
exit /b 0

:start_portal
set "P_PORT=%~1"
set "P_DIR=%~2"
set "P_LOG=%LOG_DIR%\ax-platform-portal.log"

call :is_port_up %P_PORT%
if !errorlevel! equ 0 (
  echo   [OK] Portal :%P_PORT% 이미 실행 중 - 재사용
  exit /b 0
)
if not exist "%P_DIR%" (
  echo   [FAIL] Portal 경로 없음: %P_DIR%
  exit /b 1
)

where python >nul 2>&1
if !errorlevel! equ 0 (
  call :spawn_bg "portal" "%P_DIR%" "python -m http.server %P_PORT% --bind 127.0.0.1" "%P_LOG%"
  echo   [*] Portal :%P_PORT% 기동 시작
  exit /b 0
)

where py >nul 2>&1
if !errorlevel! equ 0 (
  call :spawn_bg "portal" "%P_DIR%" "py -3 -m http.server %P_PORT% --bind 127.0.0.1" "%P_LOG%"
  echo   [*] Portal :%P_PORT% 기동 시작
  exit /b 0
)

call :spawn_bg "portal" "%P_DIR%" "npx --yes serve -l %P_PORT%" "%P_LOG%"
echo   [*] Portal :%P_PORT% 기동 시작 (npx serve)
exit /b 0

:spawn_bg
set "AX_SPAWN_DIR=%~2"
set "AX_SPAWN_CMD=%~3"
set "AX_SPAWN_LOG=%~4"
for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "$arg = '/c ' + $env:AX_SPAWN_CMD + ' > \"' + $env:AX_SPAWN_LOG + '\" 2>&1'; $p = Start-Process -FilePath 'cmd.exe' -ArgumentList $arg -WorkingDirectory $env:AX_SPAWN_DIR -WindowStyle Hidden -PassThru; $p.Id"`) do (
  echo %%P>>"%PID_FILE%"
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
