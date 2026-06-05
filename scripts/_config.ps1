<#
  Shared config loader. Reads config.json from the repo root (falls back to
  config.example.json), expands %ENV% variables in paths, and applies defaults.
  Dot-source this from other scripts:  . "$PSScriptRoot\_config.ps1"
#>
function Get-EodConfig {
  $repo = Split-Path $PSScriptRoot -Parent
  $cfgPath = Join-Path $repo 'config.json'
  if (-not (Test-Path $cfgPath)) { $cfgPath = Join-Path $repo 'config.example.json' }
  $cfg = Get-Content -Raw $cfgPath | ConvertFrom-Json

  function Expand([string]$p) { [System.Environment]::ExpandEnvironmentVariables($p) }

  $logDir     = if ($cfg.logDir)     { Expand $cfg.logDir }     else { Join-Path $repo 'logs' }
  $reportsDir = if ($cfg.reportsDir) { Expand $cfg.reportsDir } else { Join-Path $repo 'reports' }
  $dataDir    = if ($cfg.dataDir)    { Expand $cfg.dataDir }    else { Join-Path $repo 'data' }
  $roots      = @($cfg.scanRoots | ForEach-Object { Expand $_ })

  [pscustomobject]@{
    Repo        = $repo
    User        = if ($cfg.user) { $cfg.user } else { 'User' }
    ShiftStart  = if ($cfg.shiftStart) { $cfg.shiftStart } else { '18:00' }
    ShiftEnd    = if ($cfg.shiftEnd)   { $cfg.shiftEnd }   else { '03:00' }
    ScanRoots   = $roots
    LogDir      = $logDir
    ReportsDir  = $reportsDir
    DataDir     = $dataDir
    SlackUserId = $cfg.slackUserId
    FriendlyApps= $cfg.friendlyApps
  }
}
