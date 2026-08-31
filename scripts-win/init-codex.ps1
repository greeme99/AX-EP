<#
.SYNOPSIS
    Codex 프로젝트 지침만 초기화한다 (Windows). init-codex.sh 이식본.
.DESCRIPTION
    Claude 자산과 사용자 전역 설정은 건드리지 않는다(비간섭).
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts-win\init-codex.ps1 AX-WMS core
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$ProjectName,
    [Parameter(Position = 1)][string]$DomainName = 'core',
    [string]$Root
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Root)) {
    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $Root = Split-Path -Parent $here
}
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')

# 경로 조작 방지 — 원본 .sh 와 동일한 검증
$pattern = '^[A-Za-z0-9._-]+$'
if ($ProjectName -notmatch $pattern -or $DomainName -notmatch $pattern) {
    Write-Host 'Error: project_name / domain_name 은 영문·숫자·점·밑줄·하이픈만 허용된다.' -ForegroundColor Red
    exit 1
}

$TemplateFile = Join-Path $Root '.codex-templates\project-AGENTS.md.tpl'
$ProjectDir   = Join-Path $Root $ProjectName
$TargetFile   = Join-Path $ProjectDir 'AGENTS.md'

if (-not (Test-Path -LiteralPath $TemplateFile)) {
    Write-Host ('Error: 템플릿 없음 - ' + $TemplateFile) -ForegroundColor Red
    exit 1
}

New-Item -ItemType Directory -Path $ProjectDir -Force | Out-Null

if (-not (Test-Path -LiteralPath $TargetFile)) {
    $content = Get-Content -LiteralPath $TemplateFile -Raw -Encoding UTF8
    $content = $content -replace '<PROJECT_NAME>', $ProjectName -replace '<DOMAIN_NAME>', $DomainName
    # UTF-8 BOM 없이 저장 (마크다운은 BOM 불필요)
    [System.IO.File]::WriteAllText($TargetFile, $content, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host ('[생성] ' + $TargetFile) -ForegroundColor Green
}
else {
    Write-Host ('[유지] ' + $TargetFile + ' (이미 존재함)') -ForegroundColor DarkGray
}

Write-Host '[비간섭] Claude 자산과 사용자 전역 설정은 변경하지 않았습니다.' -ForegroundColor DarkGray
