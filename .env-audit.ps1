$ErrorActionPreference = 'SilentlyContinue'
$root = 'C:\Users\user\Downloads\Workspace\AX-EP'
$out  = Join-Path $root '.env-audit.txt'
Set-Content -Path $out -Value "# AX-EP Environment Audit" -Encoding UTF8
function W($t){ Add-Content -Path $out -Value $t -Encoding UTF8 }

W "## package.json (depth<=5, excl node_modules/harness_backup)"
Get-ChildItem -Path $root -Recurse -Depth 5 -Filter package.json -File |
  Where-Object { $_.FullName -notmatch 'node_modules|harness_backup|\.pnpm-store' } |
  ForEach-Object { W ($_.FullName.Replace($root+'\','')) }

W ""
W "## node_modules dirs (depth<=5)"
Get-ChildItem -Path $root -Recurse -Depth 5 -Directory -Filter node_modules |
  Where-Object { $_.FullName -notmatch 'node_modules\\.*node_modules|harness_backup' } |
  ForEach-Object { W ($_.FullName.Replace($root+'\','')) }

W ""
W "## lockfiles"
Get-ChildItem -Path $root -Recurse -Depth 5 -File |
  Where-Object { $_.Name -in @('pnpm-lock.yaml','package-lock.json','yarn.lock','pnpm-workspace.yaml','requirements.txt','pyproject.toml','poetry.lock') -and $_.FullName -notmatch 'node_modules|harness_backup|\.pnpm-store' } |
  ForEach-Object { W ($_.FullName.Replace($root+'\','')) }

W ""
W "## env files / examples"
Get-ChildItem -Path $root -Recurse -Depth 5 -File -Force |
  Where-Object { $_.Name -like '.env*' -and $_.FullName -notmatch 'node_modules|harness_backup|\.pnpm-store' } |
  ForEach-Object { W ($_.FullName.Replace($root+'\','')) }

W ""
W "## python venvs"
Get-ChildItem -Path $root -Recurse -Depth 4 -Directory -Force |
  Where-Object { $_.Name -in @('.venv','venv','env') -and $_.FullName -notmatch 'node_modules|harness_backup' } |
  ForEach-Object { W ($_.FullName.Replace($root+'\','')) }

W ""
W "## shell scripts (.sh) tracked at top level and modules (depth<=4)"
Get-ChildItem -Path $root -Recurse -Depth 4 -File -Filter *.sh |
  Where-Object { $_.FullName -notmatch 'node_modules|harness_backup|\.pnpm-store' } |
  ForEach-Object { W ($_.FullName.Replace($root+'\','')) }

W ""
W "## DONE"
