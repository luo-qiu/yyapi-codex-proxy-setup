Option Explicit

Dim shell
Dim fso
Dim userProfile
Dim codexDirectory
Dim watchdogPath
Dim powershellPath
Dim command

Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

userProfile = shell.ExpandEnvironmentStrings("%USERPROFILE%")
codexDirectory = fso.BuildPath(userProfile, ".codex")
watchdogPath = fso.BuildPath(codexDirectory, "codex-proxy-watchdog.ps1")
powershellPath = shell.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"

If Not fso.FileExists(powershellPath) Then
    powershellPath = "powershell.exe"
End If

command = Quote(powershellPath) & " -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File " & Quote(watchdogPath)
shell.Run command, 0, True

Function Quote(value)
    Quote = Chr(34) & Replace(value, Chr(34), Chr(34) & Chr(34)) & Chr(34)
End Function
