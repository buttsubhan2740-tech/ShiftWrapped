<#
  Appends one EOD record (JSON file) to the master dataset <dataDir>/eod-history.jsonl as a
  single compact line. De-duplicates by (date + type): re-running a report for the same
  date+type REPLACES the existing record instead of duplicating it.

  Usage: powershell -File append-history.ps1 -RecordPath "path\to\record.json"
#>
param([string]$RecordPath = '', [string]$RecordJson = '')
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\_config.ps1"
$cfg = Get-EodConfig

$dataDir = $cfg.DataDir
$store   = Join-Path $dataDir 'eod-history.jsonl'
if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
if (-not (Test-Path $store))   { New-Item -ItemType File -Path $store -Force | Out-Null }

if ($RecordPath) { $RecordJson = Get-Content -Raw -Path $RecordPath }
if (-not $RecordJson) { throw "Provide -RecordPath (a .json file) or -RecordJson" }

$obj  = $RecordJson | ConvertFrom-Json
$line = ($obj | ConvertTo-Json -Depth 12 -Compress)

$kept = @()
if ((Get-Item $store).Length -gt 0) {
  foreach ($l in (Get-Content $store)) {
    if (-not $l.Trim()) { continue }
    try { $e = $l | ConvertFrom-Json } catch { $kept += $l; continue }
    if ($e.date -eq $obj.date -and $e.type -eq $obj.type) { continue }
    $kept += $l
  }
}
$kept += $line
$kept | Set-Content -Path $store -Encoding utf8
"Appended record for $($obj.date) [$($obj.type)] -> $store  (total records: $($kept.Count))"
