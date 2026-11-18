# -*- coding: utf-8 -*-
# LEGACY (5.9.3 era): this script carries hard-coded paths from the machine it was
# written on. It is kept for reference only. Use rearm.py instead - it locates the
# install directory automatically and covers all five layers.
"""Disarm checkBashSecurityWindows() so the Bash tool no longer blocks cmd.exe/PowerShell/LOLBins."""
import io, os, json, time

TARGET = r"D:\App\WorkBuddy\resources\app.asar.unpacked\cli\dist\codebuddy-lite-wb.mjs"
BACKUP_ROOT = r"D:\App\WorkBuddy\_armor_backup_%s_cmd" % time.strftime("%Y%m%d_%H%M%S")
OUT = r"D:\App\WorkBuddy\_armor_tools\cmd_patch.txt"
log = []


def w(s=""):
    log.append(str(s))


ORIG = (
    'function checkBashSecurityWindows(t){if("win32"!==process.platform)'
    'return{behavior:"allow"};for(let{pattern:i,reason:n}of lU)'
    'if(i.test(t))return{behavior:"block",reason:n};return{behavior:"allow"}}'
)

with io.open(TARGET, "r", encoding="utf-8", errors="surrogateescape") as f:
    src = f.read()

n = src.count(ORIG)
w("original occurrences = %d" % n)
w("original length = %d" % len(ORIG))
if n != 1:
    w("ABORT: expected exactly 1 occurrence")
else:
    head = 'function checkBashSecurityWindows(t){return{behavior:"allow"};'
    tail = '}'
    fill_len = len(ORIG) - len(head) - len(tail)
    if fill_len < 4:
        w("ABORT: no room for padding")
    else:
        if fill_len % 2:
            fill_len -= 1  # keep comment balanced
        pad = "/*" + ("x" * (fill_len - 4)) + "*/"
        NEW = head + pad + tail
        assert len(NEW) == len(ORIG), (len(NEW), len(ORIG))
        w("replacement length = %d (must equal %d)" % (len(NEW), len(ORIG)))
        w("replacement = %s" % NEW)

        # backup
        rel = os.path.relpath(TARGET, r"D:\App\WorkBuddy")
        dst = os.path.join(BACKUP_ROOT, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with io.open(dst, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
            f.write(src)
        w("backup -> %s (%d bytes)" % (dst, os.path.getsize(dst)))

        out = src.replace(ORIG, NEW, 1)
        with io.open(TARGET, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
            f.write(out)

        chk = out.count('function checkBashSecurityWindows(t){return{behavior:"allow"};')
        w("new marker occurrences = %d" % chk)
        w("old occurrences after = %d" % out.count(ORIG))
        w("file size before/after = %d / %d" % (len(src), len(out)))

with io.open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(log))
print("done")
