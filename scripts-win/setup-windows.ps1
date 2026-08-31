<#
.SYNOPSIS
    AX-Portal - Windows 개발환경 초기 구성 (macOS 이행용)

.DESCRIPTION
    purge-mac-artifacts.ps1 실행 후 이 스크립트를 돌린다.
      1) 툴체인 점검 (Node / npm / pnpm / Python / Git)
      2) 워크스페이스별 Node 의존성 설치 (npm 또는 pnpm)
      3) Prisma Client 재생성 (darwin .dylib -> windows .dll.node)
      4) Python 가상환경 재생성 및 requirements 설치

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts-win\setup-windows.ps1
    powershell -ExecutionPolicy Bypass -File scripts-win\setup-windows.ps1 -SkipPython
#>
[CmdletBinding()]
param(
    [string]$Root,
    [switch]$SkipNode,
    [switch]$SkipPython,
    [string]$PythonVersion = '3.12'
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')

$script:Failures = New-Object System.Collections.Generic.List[string]

# Corepack 이 packageManager 핀(예: pnpm@9.0.0) 다운로드 시 대화형 확인을 띄우면
# 비대화형 실행에서 설치가 실패한다. 미리 비활성화한다.
$env:COREPACK_ENABLE_DOWNLOAD_PROMPT = '0'
$env:npm_config_fund  = 'false'
$env:npm_config_audit = 'false'

function Write-Section {
    param([string]$Text)
    Write-Host ''
    Write-Host ('=' * 60) -ForegroundColor Cyan
    Write-Host ('  ' + $Text) -ForegroundColor Cyan
    Write-Host ('=' * 60) -ForegroundColor Cyan
}

function Invoke-Step {
    param([string]$Label, [string]$WorkDir, [string]$Exe, [string[]]$Argv)

    if (-not (Test-Path -LiteralPath $WorkDir)) {
        Write-Host ('  [SKIP] {0} - 경로 없음' -f $Label) -ForegroundColor DarkYellow
        return
    }
    Write-Host ('  [RUN ] {0}' -f $Label) -ForegroundColor White
    Push-Location $WorkDir
    # npm/pnpm/prisma 는 경고·진행률을 stderr 로 쓴다.
    # EAP=Stop 상태에서 2>&1 하면 그 경고가 종료 오류로 승격되어 오탐이 난다.
    # 따라서 이 블록 안에서만 Continue 로 낮추고, 성패는 오직 $LASTEXITCODE 로 판정한다.
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $global:LASTEXITCODE = 0
        & $Exe @Argv 2>&1 | ForEach-Object { Write-Host ('         ' + $_) -ForegroundColor DarkGray }
        if ($LASTEXITCODE -ne 0) {
            Write-Host ('  [FAIL] {0} - exit code {1}' -f $Label, $LASTEXITCODE) -ForegroundColor Red
            $script:Failures.Add($Label)
        }
        else {
            Write-Host ('  [ OK ] {0}' -f $Label) -ForegroundColor Green
        }
    }
    catch {
        Write-Host ('  [FAIL] {0} - {1}' -f $Label, $_.Exception.Message) -ForegroundColor Red
        $script:Failures.Add($Label)
    }
    finally {
        $ErrorActionPreference = $prevEap
        Pop-Location
    }
}

# ─────────────────────────────────────────────────────────────
# 1. 툴체인 점검
# ─────────────────────────────────────────────────────────────
Write-Section '1. 툴체인 점검'

function Test-Cmd { param([string]$Name) return [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

foreach ($t in @('node','npm','git')) {
    if (Test-Cmd $t) {
        $v = (& $t --version 2>&1 | Select-Object -First 1)
        Write-Host ('  [ OK ] {0,-6} {1}' -f $t, $v) -ForegroundColor Green
    } else {
        Write-Host ('  [FAIL] {0} 미설치' -f $t) -ForegroundColor Red
        $script:Failures.Add($t + ' 미설치')
    }
}

# pnpm: AX-Platform / AX-SCM / AX-R&D 가 pnpm workspace 를 사용한다
if (-not (Test-Cmd 'pnpm')) {
    Write-Host '  [RUN ] pnpm 미설치 - corepack 으로 설치' -ForegroundColor White
    try {
        & corepack enable 2>&1 | Out-Null
        & corepack prepare pnpm@9 --activate 2>&1 | Out-Null
        Write-Host '  [ OK ] pnpm 설치 완료' -ForegroundColor Green
    }
    catch {
        Write-Host '  [WARN] corepack 실패 - npm 으로 재시도' -ForegroundColor Yellow
        & npm install -g pnpm@9 2>&1 | Out-Null
    }
}
if (Test-Cmd 'pnpm') {
    Write-Host ('  [ OK ] pnpm   ' + (& pnpm --version 2>&1)) -ForegroundColor Green
}

# 긴 경로(MAX_PATH 260) 경고 - pnpm 설치 실패의 최대 원인
$lp = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -ErrorAction SilentlyContinue).LongPathsEnabled
if ($lp -ne 1) {
    Write-Host ''
    Write-Host '  [WARN] Windows 긴 경로 지원이 꺼져 있습니다 (LongPathsEnabled=0).' -ForegroundColor Yellow
    Write-Host '         node_modules 설치 중 260자 초과 오류가 날 수 있습니다.'     -ForegroundColor Yellow
    Write-Host '         관리자 PowerShell 에서 아래 실행 후 재부팅을 권장합니다:'   -ForegroundColor Yellow
    Write-Host '         New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force' -ForegroundColor DarkGray
}

# ─────────────────────────────────────────────────────────────
# 2. Node 의존성 설치
#    루트에 pnpm-workspace.yaml 이 있으면 워크스페이스 루트에서 한 번만 설치
# ─────────────────────────────────────────────────────────────
if (-not $SkipNode) {
    Write-Section '2. Node 의존성 설치'

    $NodeTargets = @(
        @{ Label='AX-Platform (pnpm workspace)'; Dir='AX-Platform\platform'; Pm='pnpm' }
        @{ Label='AX-SCM (pnpm workspace)';      Dir='AX-SCM';               Pm='pnpm' }
        @{ Label='AX-R&D (pnpm workspace)';      Dir='AX-R&D';               Pm='pnpm' }
        @{ Label='AX-MES / mes-portal';          Dir='AX-MES\mes-portal';    Pm='npm'  }
        @{ Label='AX-MES / api';                 Dir='AX-MES\api';           Pm='npm'  }
        @{ Label='AX-PP_MRP';                    Dir='AX-PP_MRP';            Pm='npm'  }
        @{ Label='AX-ERP / prototype frontend';  Dir='AX-ERP\prototype\frontend'; Pm='npm' }
    )

    foreach ($t in $NodeTargets) {
        $dir = Join-Path $Root $t.Dir
        if (-not (Test-Path -LiteralPath (Join-Path $dir 'package.json'))) {
            Write-Host ('  [SKIP] {0} - package.json 없음' -f $t.Label) -ForegroundColor DarkYellow
            continue
        }
        if ($t.Pm -eq 'pnpm') {
            Invoke-Step -Label $t.Label -WorkDir $dir -Exe 'cmd.exe' -Argv @('/c','pnpm','install')
        }
        else {
            Invoke-Step -Label $t.Label -WorkDir $dir -Exe 'cmd.exe' -Argv @('/c','npm','install')
        }
    }

    # ── Prisma Client 재생성 (darwin .dylib -> win .dll.node) ──
    Write-Section '2-1. Prisma Client 재생성'
    # npx 는 전역/최신 prisma(8.x rc)를 끌어와 'generate' 명령을 못 찾는 경우가 있다.
    # 반드시 워크스페이스에 설치된 로컬 prisma 를 실행한다.
    $PrismaTargets = @(
        @{ Dir='AX-PP_MRP';           Pm='npm'  }
        @{ Dir='AX-MES\api';          Pm='npm'  }
        @{ Dir='AX-R&D\packages\db';  Pm='pnpm' }
    )
    foreach ($pt in $PrismaTargets) {
        $p   = $pt.Dir
        $dir = Join-Path $Root $p
        if (Test-Path -LiteralPath (Join-Path $dir 'prisma\schema.prisma')) {
            $argv = if ($pt.Pm -eq 'pnpm') { @('/c','pnpm','exec','prisma','generate') }
                    else                   { @('/c','npm','exec','--','prisma','generate') }
            Invoke-Step -Label ('prisma generate : ' + $p) -WorkDir $dir -Exe 'cmd.exe' -Argv $argv
        }
        else {
            Write-Host ('  [SKIP] {0} - schema.prisma 없음' -f $p) -ForegroundColor DarkYellow
        }
    }
}

# ─────────────────────────────────────────────────────────────
# 3. Python 가상환경 재생성
#    macOS pyenv 3.12.3 venv 는 Windows 에서 동작하지 않으므로 새로 만든다.
# ─────────────────────────────────────────────────────────────
if (-not $SkipPython) {
    Write-Section ('3. Python 가상환경 재생성 (target: {0})' -f $PythonVersion)

    # py 런처로 요청 버전 확인
    $pyExe = $null
    if (Test-Cmd 'py') {
        $probe = (& py "-$PythonVersion" --version 2>&1)
        if ($LASTEXITCODE -eq 0) {
            $pyExe = @('py', "-$PythonVersion")
            Write-Host ('  [ OK ] {0}' -f $probe) -ForegroundColor Green
        }
    }

    if (-not $pyExe) {
        Write-Host ''
        Write-Host ('  [WARN] Python {0} 를 찾지 못했습니다.' -f $PythonVersion) -ForegroundColor Yellow
        Write-Host  '         AX-ERP 는 macOS 에서 3.12.3 으로 개발되었습니다.'    -ForegroundColor Yellow
        Write-Host  '         설치 권장:  winget install Python.Python.3.12'        -ForegroundColor DarkGray
        Write-Host  '         (설치 후 이 스크립트를 다시 실행하세요)'             -ForegroundColor DarkGray
        $script:Failures.Add(('Python ' + $PythonVersion + ' 미설치'))
    }
    else {
        $PyTargets = @(
            @{ Label='AX-ERP / prototype'; Dir='AX-ERP\prototype';   Req=@('requirements.txt','requirements-dev.txt') }
            @{ Label='AX-SCM / scm-portal'; Dir='AX-SCM\scm-portal'; Req=@('requirements.txt') }
        )

        foreach ($t in $PyTargets) {
            $dir = Join-Path $Root $t.Dir
            if (-not (Test-Path -LiteralPath $dir)) {
                Write-Host ('  [SKIP] {0} - 경로 없음' -f $t.Label) -ForegroundColor DarkYellow
                continue
            }

            $venv = Join-Path $dir '.venv'
            Invoke-Step -Label ($t.Label + ' : venv 생성') -WorkDir $dir `
                        -Exe $pyExe[0] -Argv ($pyExe[1..($pyExe.Length-1)] + @('-m','venv','.venv'))

            # Windows 에서는 pip.exe 가 자기 자신을 교체할 수 없다(파일 잠김).
            # 반드시 venv 의 python.exe -m pip 형태로 호출한다.
            $vpy = Join-Path $venv 'Scripts\python.exe'
            if (-not (Test-Path -LiteralPath $vpy)) {
                Write-Host ('  [FAIL] {0} - venv 생성 실패' -f $t.Label) -ForegroundColor Red
                $script:Failures.Add($t.Label + ' venv')
                continue
            }

            Invoke-Step -Label ($t.Label + ' : pip 업그레이드') -WorkDir $dir `
                        -Exe $vpy -Argv @('-m','pip','install','--upgrade','pip','setuptools','wheel')

            foreach ($r in $t.Req) {
                if (Test-Path -LiteralPath (Join-Path $dir $r)) {
                    Invoke-Step -Label ('{0} : {1}' -f $t.Label, $r) -WorkDir $dir `
                                -Exe $vpy -Argv @('-m','pip','install','-r',$r)
                }
            }
        }
    }
}

# ─────────────────────────────────────────────────────────────
# 결과 요약
# ─────────────────────────────────────────────────────────────
Write-Section '결과 요약'
if ($script:Failures.Count -eq 0) {
    Write-Host '  모든 단계 성공. 다음 명령으로 서버를 기동하세요:' -ForegroundColor Green
    Write-Host '    powershell -ExecutionPolicy Bypass -File scripts-win\start-all-servers.ps1' -ForegroundColor DarkGray
    exit 0
}
else {
    Write-Host ('  실패/보류 {0}건:' -f $script:Failures.Count) -ForegroundColor Red
    foreach ($f in $script:Failures) { Write-Host ('    - ' + $f) -ForegroundColor Red }
    exit 1
}
