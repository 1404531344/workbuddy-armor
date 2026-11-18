# LEGACY (5.9.3 era): hard-coded paths, kept for reference.
# Use rearm.py + rearm.bat instead - they auto-detect the install directory.
$ErrorActionPreference = 'Continue'
$wb  = 'D:\App\WorkBuddy'
$log = 'D:\App\WorkBuddy\_armor_tools\rebuild_step2.txt'
$L = New-Object System.Collections.ArrayList
function W($s){ [void]$L.Add([string]$s); Write-Host $s }

W ("=== REBUILD STEP2 " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " ===")

# 1. start elevated
W "starting WorkBuddy (RunAs)..."
try {
  Start-Process -FilePath "$wb\WorkBuddy.exe" -Verb RunAs -ErrorAction Stop
  W "  Start-Process returned"
} catch {
  W ("  Start FAIL: " + $_.Exception.Message)
}

# 2. poll for processes
$n = 0
for ($i=0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 2
  $n = @(Get-Process WorkBuddy -ErrorAction SilentlyContinue).Count
  if ($n -gt 3) { break }
}
W ("proc count after wait=" + $n)
if ($n -eq 0) {
  W "ZERO PROCS - trying non-elevated launch"
  try { Start-Process -FilePath "$wb\WorkBuddy.exe" -ErrorAction Stop } catch { W ("  fail: " + $_.Exception.Message) }
  Start-Sleep -Seconds 15
  $n = @(Get-Process WorkBuddy -ErrorAction SilentlyContinue).Count
  W ("proc count retry=" + $n)
}
foreach($p in @(Get-Process WorkBuddy -ErrorAction SilentlyContinue)){
  W ("  pid=" + $p.Id + " hwnd=" + $p.MainWindowHandle)
}

# 3. armor mcp log (connector)
$al = "$wb\_armor_tools\armor_mcp.log"
if (Test-Path $al) {
  W "--- armor_mcp.log tail ---"
  Get-Content $al -Tail 8 | ForEach-Object { W ("  " + $_) }
}

[IO.File]::WriteAllLines($log, $L, (New-Object System.Text.UTF8Encoding($false)))
