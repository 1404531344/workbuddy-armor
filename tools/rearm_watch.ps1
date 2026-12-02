# WorkBuddy armor watchdog (v14) - works with the versioned layout (versions/<ver>/resources).
# Every 5 minutes: ask rearm.py --verify. If it says NEEDS PATCH, re-run rearm.py.
# All patch logic lives in rearm.py so there is only one implementation to keep correct.
$ErrorActionPreference = 'SilentlyContinue'
$tools = 'D:\App\WorkBuddy\_armor_tools'
$py    = 'C:\Users\fz\AppData\Local\Programs\Python\Python312\python.exe'
$logF  = Join-Path $tools 'rearm_watch.log'
$intervalSec = 300

function Log($msg) {
    $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -LiteralPath $logF -Value $line -Encoding UTF8
}

function Verify {
    & $py (Join-Path $tools 'rearm.py') --verify 2>&1 | Out-Null
    return ($LASTEXITCODE -eq 0)
}

function CurrentBuild {
    $exe = Get-Item 'D:\App\WorkBuddy\WorkBuddy.exe' -ErrorAction SilentlyContinue
    $v = if ($exe) { $exe.VersionInfo.FileVersion } else { 'unknown' }
    $dir = Get-ChildItem 'D:\App\WorkBuddy\versions' -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    return ('{0}|{1}' -f $v, $(if ($dir) { $dir.Name } else { 'legacy' }))
}

Log ('watch started  build=' + (CurrentBuild))

while ($true) {
    if (-not (Verify)) {
        Log ('armor missing on build ' + (CurrentBuild) + ' -> rearming')
        $out = (& $py (Join-Path $tools 'rearm.py') 2>&1 | Out-String)
        Log ($out.Trim())
        if (Verify) {
            Log 'rearm OK - restart WorkBuddy to apply'
            try {
                [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
                $tpl = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
                $n = $tpl.GetElementsByTagName('text')
                $n.Item(0).AppendChild($tpl.CreateTextNode('WorkBuddy armor re-applied')) | Out-Null
                $n.Item(1).AppendChild($tpl.CreateTextNode('The app updated. Patch is on disk; restart WorkBuddy to load it.')) | Out-Null
                [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('WorkBuddy armor').Show([Windows.UI.Notifications.ToastNotification]::new($tpl))
            } catch { }
        } else {
            Log 'rearm FAILED'
        }
    }
    Start-Sleep -Seconds $intervalSec
}
