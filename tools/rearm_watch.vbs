' WorkBuddy armor watchdog launcher.
' Resolves its own folder, so it works from any install location.
Option Explicit

Dim sh, fso, here, ps1, cmd
Set sh  = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

here = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = here
ps1 = here & "\rearm_watch.ps1"

If Not fso.FileExists(ps1) Then
    MsgBox "rearm_watch.ps1 not found next to this launcher:" & vbCrLf & ps1, 16, "WorkBuddy Armor"
    WScript.Quit 2
End If

cmd = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File """ & ps1 & """"
sh.Run cmd, 0, False
