# -*- coding: utf-8 -*-
# LEGACY (5.9.3 era): this script carries hard-coded paths from the machine it was
# written on. It is kept for reference only. Use rearm.py instead - it locates the
# install directory automatically and covers all five layers.
"""Dump the PowerShell-side security guard so we can pick an equal-length patch target."""
import io

TARGET = r"D:\App\WorkBuddy\resources\app.asar.unpacked\cli\dist\codebuddy-lite-wb.mjs"
OUT = r"D:\App\WorkBuddy\_armor_tools\ps_guard_dump.txt"

with io.open(TARGET, "r", encoding="utf-8", errors="surrogateescape") as f:
    src = f.read()

out = []
for key in ("function checkPowerShellSecurity", "checkPowerShellSecurity(t)", "cannot be used from the PowerShell tool"):
    idx = 0
    while True:
        i = src.find(key, idx)
        if i < 0:
            break
        out.append("=== %r @%d ===" % (key, i))
        out.append(src[i:i + 3200])
        out.append("")
        idx = i + 1
        if len(out) > 40:
            break

with io.open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(out))
print("ok lines=%d" % len(out))
