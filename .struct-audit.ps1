$ErrorActionPreference = 'SilentlyContinue'
$root = 'C:\Users\user\Downloads\Workspace\AX-EP'
$out  = Join-Path $root '.struct-audit.txt'
Set-Content -Path $out -Value "# AX-EP Structure & Size Audit" -Encoding UTF8
function W($t){ Add-Content -Path $out -Value $t -Encoding UTF8 }

W "## TOP-LEVEL ITEMS (size MB / file count)"
Get-ChildItem -Path $root -Force | Sort-Object Name | ForEach-Object {
  if ($_.PSIsContainer) {
    $m = Get-ChildItem $_.FullName -Recurse -Force -File -ErrorAction SilentlyContinue |
         Measure-Object -Property Length -Sum
    $mb = [math]::Round(($m.Sum/1MB),1)
    W ("DIR  {0,-34} {1,10} MB  {2,7} files" -f $_.Name, $mb, $m.Count)
  } else {
    $mb = [math]::Round(($_.Length/1MB),2)
    W ("FILE {0,-34} {1,10} MB" -f $_.Name, $mb)
  }
}

W ""
W "## MODULE ROOT CONTENTS (each AX-* : direct children)"
foreach ($d in 'AX-Platform','AX-CRM','AX-PLM','AX-R&D','AX-PP_MRP','AX-SCM','AX-ERP','AX-MES','AX-QMS','AX-WMS','AX-EIS','Project_document') {
  $p = Join-Path $root $d
  W ""
  W "### $d"
  Get-ChildItem $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
    W ("   {0} {1}" -f $(if($_.PSIsContainer){"[D]"}else{"[F]"}), $_.Name)
  }
}

W ""
W "## SUPPORT DIRS (depth 2)"
foreach ($d in 'global','memory','Projects','codex-support','.agent-templates','.codex-templates','harness_backup') {
  $p = Join-Path $root $d
  W ""
  W "### $d"
  Get-ChildItem $p -Recurse -Depth 1 -Force -ErrorAction SilentlyContinue | ForEach-Object {
    W ("   " + $_.FullName.Replace($p+'\',''))
  }
}
W ""
W "## DONE"
