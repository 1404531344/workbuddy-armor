# LEGACY (5.9.3 era): hard-coded paths, kept for reference.
# Use rearm.py + rearm.bat instead - they auto-detect the install directory.
$ErrorActionPreference = 'Continue'
$wb  = 'D:\App\WorkBuddy'
$log = 'D:\App\WorkBuddy\_armor_tools\rebuild_step1.txt'
$L = New-Object System.Collections.ArrayList
function W($s){ [void]$L.Add([string]$s); Write-Host $s }

W ("=== REBUILD STEP1 " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " ===")

# --- 1. kill WorkBuddy ---
$procs = @(Get-Process WorkBuddy -ErrorAction SilentlyContinue)
W ("kill: found " + $procs.Count + " procs")
foreach($p in $procs){
  try { $p.Kill(); W ("  killed pid=" + $p.Id) }
  catch { W ("  FAIL pid=" + $p.Id + " : " + $_.Exception.Message) }
}
Start-Sleep -Seconds 3
$left = @(Get-Process WorkBuddy -ErrorAction SilentlyContinue)
W ("after kill remaining=" + $left.Count)
if ($left.Count -gt 0) {
  W "ABORT: still running, cannot patch safely"
  [IO.File]::WriteAllLines($log, $L, (New-Object System.Text.UTF8Encoding($false)))
  exit 2
}

# --- 2. restore pristine mjs (5.11.3 factory) ---
$srcMjs = Join-Path $wb '_rearm_backup_20261114_212029\resources\app.asar.unpacked\cli\dist\codebuddy-lite-wb.mjs'
$dstMjs = Join-Path $wb 'resources\app.asar.unpacked\cli\dist\codebuddy-lite-wb.mjs'
if (Test-Path $srcMjs) {
  Copy-Item -LiteralPath $srcMjs -Destination $dstMjs -Force
  $h = (Get-FileHash $dstMjs -Algorithm MD5).Hash
  W ("mjs restored: " + (Get-Item $dstMjs).Length + " md5=" + $h)
} else { W "mjs backup MISSING"; exit 3 }

# --- 3. restore 20 pristine tpl ---
$bakRoot = Join-Path $wb '_rearm_backup_20261114_211227'
$tpls = @(Get-ChildItem $bakRoot -Recurse -File -Filter *.tpl)
W ("tpl backup files=" + $tpls.Count)
$ok = 0; $bad = 0
foreach($f in $tpls){
  $rel = $f.FullName.Substring($bakRoot.Length + 1)
  $dst = Join-Path $wb $rel
  try { Copy-Item -LiteralPath $f.FullName -Destination $dst -Force; $ok++ }
  catch { $bad++; W ("  tpl FAIL " + $rel + " : " + $_.Exception.Message) }
}
W ("tpl restored ok=$ok bad=$bad")

# --- 4. run rearm (real patch) ---
$py = (Get-Command python -ErrorAction SilentlyContinue).Source
if (-not $py) { W "no python"; exit 4 }
W "--- running rearm.py ---"
$out = & $py (Join-Path $wb '_armor_tools\rearm.py') 2>&1 | Out-String
W $out

# --- 5. new backup dir? ---
W "--- backup dirs ---"
Get-ChildItem $wb -Directory -Filter '_rearm_backup_*' | Sort-Object Name | ForEach-Object {
  W ("  " + $_.Name + "  " + $_.LastWriteTime.ToString('MM-dd HH:mm:ss'))
}

# --- 6. post state ---
W "--- post mjs ---"
W ("bytes=" + (Get-Item $dstMjs).Length + " md5=" + (Get-FileHash $dstMjs -Algorithm MD5).Hash)

[IO.File]::WriteAllLines($log, $L, (New-Object System.Text.UTF8Encoding($false)))
