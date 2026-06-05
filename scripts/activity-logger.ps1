<#
  EOD Report - app activity logger (config-driven).
  Samples the foreground (active) window once a minute and appends the app name to a per-day
  CSV in the configured logDir. Skips idle time (no input > 4 min). This provides the real
  app/editing-time numbers used by the report.

  Start at login on Windows (no admin): put start-logger.vbs in your Startup folder
  (shell:startup). Stop: end the powershell process running this script.
#>
$ErrorActionPreference = 'SilentlyContinue'
. "$PSScriptRoot\_config.ps1"
$cfg = Get-EodConfig
$logDir = $cfg.LogDir
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }

$friendly = @{}
if ($cfg.FriendlyApps) { $cfg.FriendlyApps.PSObject.Properties | ForEach-Object { $friendly[$_.Name] = $_.Value } }

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32EOD {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
  [StructLayout(LayoutKind.Sequential)] public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
  [DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
}
"@

function Get-IdleSeconds {
  $lii = New-Object Win32EOD+LASTINPUTINFO
  $lii.cbSize = [System.Runtime.InteropServices.Marshal]::SizeOf($lii)
  [void][Win32EOD]::GetLastInputInfo([ref]$lii)
  return ([Environment]::TickCount - $lii.dwTime) / 1000
}

while ($true) {
  try {
    if ((Get-IdleSeconds) -lt 240) {
      $hwnd = [Win32EOD]::GetForegroundWindow()
      $procId = 0; [void][Win32EOD]::GetWindowThreadProcessId($hwnd,[ref]$procId)
      $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
      if ($proc) {
        $name = $proc.ProcessName
        $app  = if ($friendly.ContainsKey($name)) { $friendly[$name] } else { $name }
        $csv  = Join-Path $logDir ("activity-{0}.csv" -f (Get-Date -Format 'yyyy-MM-dd'))
        if (-not (Test-Path $csv)) { 'time,app' | Out-File $csv -Encoding utf8 }
        ('{0},{1}' -f (Get-Date -Format 'HH:mm'), ($app -replace ',',' ')) | Out-File $csv -Append -Encoding utf8
      }
    }
  } catch {}
  Start-Sleep -Seconds 60
}
