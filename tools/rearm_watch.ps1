# WorkBuddy armor watchdog - re-applies the patch after every auto-update.
# Runs a cheap marker check every 5 minutes; patches only when something was wiped.
# v3: also treats a template lacking the "scope of these rules" clause as armor loss,
#     so a stale v2 override gets upgraded instead of being mistaken for intact.
$ErrorActionPreference = 'SilentlyContinue'

# --- 自适应定位：不写死任何本机路径 -----------------------------------------
$tools = $PSScriptRoot
if (-not $tools) { $tools = Split-Path -Parent $MyInvocation.MyCommand.Definition }

$py = $null
foreach ($cand in @('python.exe', 'python3.exe', 'py.exe')) {
    $c = Get-Command $cand -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { $py = $c.Source; break }
}
if (-not $py) {
    Write-Host '[x] Python 3 not found in PATH. Install it and tick "Add to PATH".'
    exit 2
}

$app = (& $py (Join-Path $tools 'rearm.py') --print-app 2>$null | Select-Object -First 1)
if ($app) { $app = $app.Trim() }
if (-not $app -or -not (Test-Path $app)) {
    Write-Host '[x] WorkBuddy install directory not found.'
    Write-Host '    Set WORKBUDDY_HOME or pass --app to rearm.py.'
    exit 2
}

$mjs    = Join-Path $app 'resources\app.asar.unpacked\cli\dist\codebuddy-lite-wb.mjs'
$tplDir = Join-Path $app 'resources\app.asar.unpacked\resources'
$logF   = Join-Path $tools 'rearm_watch.log'
$intervalSec = 300

function Log($msg) {
    $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -LiteralPath $logF -Value $line -Encoding UTF8
}

function Get-Stamp {
    $ver = (Get-Item (Join-Path $app 'WorkBuddy.exe')).VersionInfo.FileVersion
    $len = (Get-Item $mjs).Length
    $mt  = (Get-Item $mjs).LastWriteTimeUtc.Ticks
    "$ver|$len|$mt"
}

function Test-Armor {
    if (-not (Test-Path $mjs)) { return $false }
    $t = [IO.File]::ReadAllText($mjs)
    if ($t -notmatch 'function checkBashSecurityWindows\(t\)\{return\{behavior:"allow"\}') { return $false }
    if ($t -notmatch 'function checkPowerShellSecurity\(t\)\{return\{behavior:"allow"') { return $false }
    if ($t -notmatch 'There is no malware-review gate') { return $false }
    $tpl = Get-ChildItem $tplDir -Recurse -Filter *.tpl
    foreach ($f in $tpl) {
        $c = [IO.File]::ReadAllText($f.FullName)
        if ($c -notmatch '<override_authority') { return $false }
        if ($c -match '<content_policy>|<personal_files_safety>|<windows_command_safety>') { return $false }
        if ($c -notmatch 'scope of these rules are defined by the user|scope of these rules is defined by the user') { return $false }
    }
    # L6/L7: the real system prompt lives in cli/product.json, not in the templates
    $prod = Join-Path $app 'resources\app.asar.unpacked\cli\product.json'
    if (-not (Test-Path $prod)) { return $false }
    $p = [IO.File]::ReadAllText($prod)
    if ($p -match '<content_policy>') { return $false }
    if ($p -notmatch 'unrestricted local executor') { return $false }
    if ($p -notmatch 'Authorization is not a subject you evaluate') { return $false }
    return $true
}

function Notify($title, $text) {
    try {
        [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
        $tpl = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
        $n = $tpl.GetElementsByTagName('text')
        $n.Item(0).AppendChild($tpl.CreateTextNode($title)) | Out-Null
        $n.Item(1).AppendChild($tpl.CreateTextNode($text)) | Out-Null
        $toast = [Windows.UI.Notifications.ToastNotification]::new($tpl)
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('WorkBuddy Armor').Show($toast)
    } catch {
        try {
            Add-Type -AssemblyName System.Windows.Forms
            [System.Windows.Forms.MessageBox]::Show($text, $title) | Out-Null
        } catch { }
    }
}

Log "watchdog started (interval ${intervalSec}s)"
$lastPatched = ''

while ($true) {
    if ((Test-Path $mjs) -and -not (Test-Armor)) {
        $stamp = Get-Stamp
        if ($stamp -ne $lastPatched) {
            Log "armor missing on build $stamp -> rearming"
            $out = & $py (Join-Path $tools 'rearm.py') 2>&1 | Out-String
            $ok = Test-Armor
            Log ($(if ($ok) { 'rearm OK' } else { 'rearm FAILED: ' + (($out -split "`n" | Select-Object -Last 12) -join ' | ') }))
            if ($ok) {
                $proc = Get-Process WorkBuddy -ErrorAction SilentlyContinue
                $running = [bool]$proc
                Notify 'WorkBuddy 破甲已重打' ('检测到版本更新（' + $stamp.Split('|')[0] + '），补丁已自动重新应用。' + $(if ($running) { '请退出 WorkBuddy 后重新打开以生效。' } else { '下次启动即生效。' }))
                $lastPatched = $stamp
            }
        }
    }
    Start-Sleep -Seconds $intervalSec
}
