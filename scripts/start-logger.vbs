' Launches the EOD activity logger hidden (no console window) at login.
' Place a shortcut to this file in your Startup folder (run: shell:startup).
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
sh.Run "powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -NonInteractive -File """ & scriptDir & "\activity-logger.ps1""", 0, False
