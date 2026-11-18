' Silent launcher for the WorkBuddy armor watchdog
Set sh = CreateObject("WScript.Shell")
q = Chr(34)
sh.CurrentDirectory = "D:\App\WorkBuddy\_armor_tools"
cmd = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File " & q & "D:\App\WorkBuddy\_armor_tools\rearm_watch.ps1" & q
sh.Run cmd, 0, False
