<#
.SYNOPSIS
    Claude Agent 구조 설치/업데이트 (Windows). init-agents.sh 이식본.
.DESCRIPTION
    기존 파일은 절대 덮어쓰지 않는다(생성/유지 원칙).
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts-win\init-agents.ps1 my_project core
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$ProjectName,
    [Parameter(Position = 1)][string]$DomainName,
    [string]$Root
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')

$pattern = '^[A-Za-z0-9._-]+$'
if ($ProjectName -notmatch $pattern) {
    Write-Host 'Error: project_name 은 영문·숫자·점·밑줄·하이픈만 허용된다.' -ForegroundColor Red; exit 1
}
if ($DomainName -and $DomainName -notmatch $pattern) {
    Write-Host 'Error: domain_name 은 영문·숫자·점·밑줄·하이픈만 허용된다.' -ForegroundColor Red; exit 1
}

$TemplateDir = Join-Path $Root '.agent-templates'
$ProjectDir  = Join-Path $Root $ProjectName

Write-Host '======================================================' -ForegroundColor Cyan
Write-Host ('  Agent 구조 설치/업데이트 시작: ' + $ProjectName)     -ForegroundColor Cyan
Write-Host '======================================================' -ForegroundColor Cyan

# 파일이 없을 때만 복사한다
function Copy-IfMissing {
    param([string]$Src, [string]$Dst)
    New-Item -ItemType Directory -Path (Split-Path -Parent $Dst) -Force | Out-Null
    if (-not (Test-Path -LiteralPath $Dst)) {
        if (Test-Path -LiteralPath $Src) {
            Copy-Item -LiteralPath $Src -Destination $Dst -Force
            Write-Host ('  [생성] ' + $Dst) -ForegroundColor Green
        } else {
            Write-Host ('  [건너뜀] 템플릿 없음: ' + $Src) -ForegroundColor DarkYellow
        }
    } else {
        Write-Host ('  [유지] ' + $Dst + ' (이미 존재함)') -ForegroundColor DarkGray
    }
}

# 없을 때만 복사 + 플레이스홀더 치환
function Copy-TemplateIfMissing {
    param([string]$Src, [string]$Dst, [string]$Placeholder, [string]$Replacement)
    New-Item -ItemType Directory -Path (Split-Path -Parent $Dst) -Force | Out-Null
    if (-not (Test-Path -LiteralPath $Dst)) {
        if (Test-Path -LiteralPath $Src) {
            $c = Get-Content -LiteralPath $Src -Raw -Encoding UTF8
            $c = $c -replace [regex]::Escape($Placeholder), $Replacement
            [System.IO.File]::WriteAllText($Dst, $c, (New-Object System.Text.UTF8Encoding($false)))
            Write-Host ('  [생성] ' + $Dst + ' (' + $Placeholder + ' 치환됨)') -ForegroundColor Green
        } else {
            Write-Host ('  [건너뜀] 템플릿 없음: ' + $Src) -ForegroundColor DarkYellow
        }
    } else {
        Write-Host ('  [유지] ' + $Dst + ' (이미 존재함)') -ForegroundColor DarkGray
    }
}

# 1. 워크스페이스 CLAUDE.md
$wsClaude = Join-Path $Root 'CLAUDE.md'
if (-not (Test-Path -LiteralPath $wsClaude)) {
    $txt = "# 전역 코딩 규칙 (Global Rules)`r`n이 파일은 워크스페이스 내 모든 프로젝트에 공통으로 적용되는 규칙입니다.`r`n"
    [System.IO.File]::WriteAllText($wsClaude, $txt, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host ('  [생성] ' + $wsClaude) -ForegroundColor Green
} else {
    Write-Host ('  [유지] ' + $wsClaude + ' (이미 존재함)') -ForegroundColor DarkGray
}

# 2. 프로젝트 폴더
New-Item -ItemType Directory -Path $ProjectDir -Force | Out-Null

# 3. 프로젝트 CLAUDE.md
Copy-TemplateIfMissing (Join-Path $TemplateDir 'project-CLAUDE.md.tpl') `
                       (Join-Path $ProjectDir 'CLAUDE.md') '<PROJECT_NAME>' $ProjectName

# 4. Agent 별 지침
Copy-IfMissing (Join-Path $TemplateDir 'planner.md')   (Join-Path $ProjectDir 'agents\planner\CLAUDE.md')
Copy-IfMissing (Join-Path $TemplateDir 'executor.md')  (Join-Path $ProjectDir 'agents\executor\CLAUDE.md')
Copy-IfMissing (Join-Path $TemplateDir 'evaluator.md') (Join-Path $ProjectDir 'agents\evaluator\CLAUDE.md')

# 5. 도메인 구성
if ($DomainName) {
    $DomainDir = Join-Path $ProjectDir ('domains\' + $DomainName)
    New-Item -ItemType Directory -Path $DomainDir -Force | Out-Null
    Copy-TemplateIfMissing (Join-Path $TemplateDir 'domain-context.md.tpl') `
                           (Join-Path $DomainDir 'context.md') '<DOMAIN_NAME>' $DomainName
    foreach ($f in @('task-plan.md','checklist.md','context-notes.md')) {
        $p = Join-Path $DomainDir $f
        if (-not (Test-Path -LiteralPath $p)) {
            New-Item -ItemType File -Path $p -Force | Out-Null
            Write-Host ('  [생성] ' + $p) -ForegroundColor Green
        } else {
            Write-Host ('  [유지] ' + $p + ' (이미 존재함)') -ForegroundColor DarkGray
        }
    }
}

# 6. 전역 설정(global\.claude)을 사용자 홈으로 동기화
$globalSrc = Join-Path $Root 'global\.claude'
$globalDst = Join-Path $env:USERPROFILE '.claude'
if (Test-Path -LiteralPath $globalSrc) {
    Write-Host ('  [동기화] 전역 스킬 및 훅을 ' + $globalDst + ' 로 복사합니다.') -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $globalDst -Force | Out-Null
    Copy-Item -Path (Join-Path $globalSrc '*') -Destination $globalDst -Recurse -Force -ErrorAction SilentlyContinue
    # Windows 에서는 chmod +x 가 불필요하다 (원본 .sh 의 find -exec chmod 단계 생략)
}

# 7. 프로젝트 템플릿 병합 (기존 파일은 덮어쓰지 않음)
$tplProj = Join-Path $Root 'Projects\_template'
if (Test-Path -LiteralPath $tplProj) {
    Write-Host '  [동기화] Projects\_template 의 추가 설정을 병합합니다.' -ForegroundColor Yellow
    $base = (Resolve-Path -LiteralPath $tplProj).Path.TrimEnd('\')
    foreach ($src in (Get-ChildItem -LiteralPath $tplProj -Recurse -File -Force -ErrorAction SilentlyContinue)) {
        $rel = $src.FullName.Substring($base.Length + 1)
        $dst = Join-Path $ProjectDir $rel
        if (-not (Test-Path -LiteralPath $dst)) {
            New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
            Copy-Item -LiteralPath $src.FullName -Destination $dst -Force
            Write-Host ('  [생성] ' + $dst) -ForegroundColor Green
        }
    }
}

Write-Host '======================================================' -ForegroundColor Cyan
Write-Host '  설치 완료' -ForegroundColor Cyan
Write-Host '======================================================' -ForegroundColor Cyan
Write-Host ('프로젝트 경로: ' + $ProjectDir)
if ($DomainName) { Write-Host ('도메인 경로:   ' + (Join-Path $ProjectDir ('domains\' + $DomainName))) }
