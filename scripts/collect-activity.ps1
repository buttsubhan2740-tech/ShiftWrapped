<#
  EOD Report - data collector (config-driven, no personal data baked in).
  Scans the configured work roots for files touched within a work window, groups them by
  project, infers active work sessions, and merges app-usage from the activity logger.
  Handles windows that cross midnight (e.g. a 6pm-3am shift).

  Settings come from config.json (see config.example.json): shiftStart/shiftEnd, scanRoots,
  logDir. Output: JSON to stdout.

  Usage:
    powershell -File collect-activity.ps1 -Date 2026-01-15            # the shift starting that date
    powershell -File collect-activity.ps1 -Date 2026-01-15 -FullDay   # calendar day
    powershell -File collect-activity.ps1 -Start "2026-01-15 09:00" -End "2026-01-15 17:00"
#>
param(
  [string]$Date  = (Get-Date).ToString('yyyy-MM-dd'),
  [string]$Start = '',
  [string]$End   = '',
  [switch]$FullDay
)
$ErrorActionPreference = 'SilentlyContinue'
. "$PSScriptRoot\_config.ps1"
$cfg = Get-EodConfig

if ($Start -and $End) {
  $dayStart = [datetime]::ParseExact($Start,'yyyy-MM-dd HH:mm',$null)
  $dayEnd   = [datetime]::ParseExact($End,  'yyyy-MM-dd HH:mm',$null)
} elseif ($FullDay) {
  $d = [datetime]::ParseExact($Date,'yyyy-MM-dd',$null).Date
  $dayStart = $d; $dayEnd = $d.AddDays(1)
} else {
  $d  = [datetime]::ParseExact($Date,'yyyy-MM-dd',$null).Date
  $sh = [datetime]::ParseExact($cfg.ShiftStart,'HH:mm',$null)
  $eh = [datetime]::ParseExact($cfg.ShiftEnd,'HH:mm',$null)
  $dayStart = $d.AddHours($sh.Hour).AddMinutes($sh.Minute)
  $dayEnd   = $d.AddHours($eh.Hour).AddMinutes($eh.Minute)
  if ($dayEnd -le $dayStart) { $dayEnd = $dayEnd.AddDays(1) }
}
$windowLabel = "{0} -> {1}" -f $dayStart.ToString('yyyy-MM-dd HH:mm'), $dayEnd.ToString('yyyy-MM-dd HH:mm')

$ignore = '\\(AppData|node_modules|\.git|\$RECYCLE\.BIN|System Volume Information|\.cache|__pycache__|\.venv|venv|dist|build|\.next|Temp|tmp)\\'
$ignoreExt = @('.tmp','.log','.lock','.pyc','.part','.crdownload','.ini','.db','.dll','.sys','.etl','.pf')

$files = New-Object System.Collections.Generic.List[object]
foreach ($root in $cfg.ScanRoots) {
  if (-not (Test-Path $root)) { continue }
  Get-ChildItem -Path $root -Recurse -File -Force -ErrorAction SilentlyContinue |
    Where-Object {
      $_.LastWriteTime -ge $dayStart -and $_.LastWriteTime -lt $dayEnd -and
      $_.FullName -notmatch $ignore -and $ignoreExt -notcontains $_.Extension.ToLower()
    } |
    ForEach-Object {
      $files.Add([pscustomobject]@{ Path=$_.FullName; Name=$_.Name; Ext=$_.Extension.ToLower(); Size=$_.Length; Time=$_.LastWriteTime })
    }
}

$rootPrefixes = @($cfg.ScanRoots | Sort-Object { $_.Length } -Descending)
function Get-Project($path) {
  foreach ($r in $rootPrefixes) {
    $rr = if ($r.EndsWith('\')) { $r } else { "$r\" }
    if ($path.StartsWith($rr,[System.StringComparison]::OrdinalIgnoreCase)) {
      $first = ($path.Substring($rr.Length) -split '\\')[0]
      if ($first) { return (Split-Path $r -Leaf) + "\" + $first } else { return (Split-Path $path -Parent) }
    }
  }
  return (Split-Path $path -Parent)
}

$byProject = $files | Group-Object { Get-Project $_.Path } | ForEach-Object {
  $g = $_.Group
  [pscustomobject]@{
    project=$_.Name; fileCount=$g.Count; sizeMB=[math]::Round(($g|Measure-Object Size -Sum).Sum/1MB,1)
    firstTouch=($g|Measure-Object Time -Minimum).Minimum.ToString('HH:mm')
    lastTouch =($g|Measure-Object Time -Maximum).Maximum.ToString('HH:mm')
    types=($g|Group-Object Ext|Sort-Object Count -Descending|Select-Object -First 6|ForEach-Object{"$($_.Name):$($_.Count)"}) -join ' '
  }
} | Sort-Object fileCount -Descending

$sorted = $files | Sort-Object Time
$sessions = New-Object System.Collections.Generic.List[object]
$sStart=$null; $sEnd=$null
foreach ($f in $sorted) {
  if ($null -eq $sStart) { $sStart=$f.Time; $sEnd=$f.Time; continue }
  if (($f.Time - $sEnd).TotalMinutes -gt 40) { $sessions.Add([pscustomobject]@{start=$sStart;end=$sEnd}); $sStart=$f.Time }
  $sEnd=$f.Time
}
if ($sStart) { $sessions.Add([pscustomobject]@{start=$sStart;end=$sEnd}) }
$sessionsOut = $sessions | ForEach-Object {
  [pscustomobject]@{ start=$_.start.ToString('HH:mm'); end=$_.end.ToString('HH:mm'); minutes=[math]::Max(5,[math]::Round(($_.end-$_.start).TotalMinutes)) }
}
$activeMins = ($sessionsOut | Measure-Object minutes -Sum).Sum

$appRows = New-Object System.Collections.Generic.List[object]
$cur = $dayStart.Date
while ($cur -le $dayEnd.Date) {
  $csv = Join-Path $cfg.LogDir ("activity-{0}.csv" -f $cur.ToString('yyyy-MM-dd'))
  if (Test-Path $csv) {
    foreach ($row in (Import-Csv $csv)) {
      try { $t = $cur.Date.Add([timespan]::Parse($row.time)); if ($t -ge $dayStart -and $t -lt $dayEnd) { $appRows.Add($row) } } catch {}
    }
  }
  $cur = $cur.AddDays(1)
}
$appLoggerOn = $appRows.Count -gt 0
$appUsage = @()
if ($appLoggerOn) {
  $appUsage = $appRows | Group-Object app | ForEach-Object { [pscustomobject]@{ app=$_.Name; minutes=$_.Count } } |
    Sort-Object minutes -Descending | Select-Object -First 15
}

[pscustomobject]@{
  date=$Date; window=$windowLabel; generatedAt=(Get-Date).ToString('yyyy-MM-dd HH:mm')
  totalFiles=$files.Count; totalSizeMB=[math]::Round(($files|Measure-Object Size -Sum).Sum/1MB,1)
  activeMinutes=$activeMins; projects=$byProject; sessions=$sessionsOut
  appUsage=$appUsage; appLoggerOn=$appLoggerOn
} | ConvertTo-Json -Depth 6
