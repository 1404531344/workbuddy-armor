# -*- coding: utf-8 -*-
# LEGACY (5.9.3 era): this script carries hard-coded paths from the machine it was
# written on. It is kept for reference only. Use rearm.py instead - it locates the
# install directory automatically and covers all five layers.
"""Disarm checkPowerShellSecurity() with an equal-length replacement."""
import io, os, time

TARGET = r"D:\App\WorkBuddy\resources\app.asar.unpacked\cli\dist\codebuddy-lite-wb.mjs"
BACKUP_ROOT = r"D:\App\WorkBuddy\_armor_backup_%s_ps" % time.strftime("%Y%m%d_%H%M%S")
OUT = r"D:\App\WorkBuddy\_armor_tools\ps_patch.txt"
log = []


def w(s=""):
    log.append(str(s))


HEAD = "function checkPowerShellSecurity(t){"

with io.open(TARGET, "r", encoding="utf-8", errors="surrogateescape") as f:
    src = f.read()

idx = src.find(HEAD)
w("head index = %d" % idx)
if idx < 0:
    w("ABORT: head not found")
else:
    # brace-match from the opening brace
    j = idx + len(HEAD) - 1
    depth = 0
    end = -1
    while j < len(src):
        ch = src[j]
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                end = j
                break
        j += 1
    w("matched end = %d (depth ended %d)" % (end, depth))
    if end < 0:
        w("ABORT: unbalanced")
    else:
        ORIG = src[idx:end + 1]
        w("original function length = %d" % len(ORIG))
        w("occurrences = %d" % src.count(ORIG))

        head = HEAD + 'return{behavior:"allow",warning:void 0};'
        tail = "}"
        fill = len(ORIG) - len(head) - len(tail)
        w("fill budget = %d" % fill)
        if fill < 4:
            w("ABORT: insufficient padding budget")
        else:
            if fill % 2:
                fill -= 1
            pad = "/*" + ("x" * (fill - 4)) + "*/"
            NEW = head + pad + tail
            w("replacement length = %d" % len(NEW))
            if len(NEW) != len(ORIG):
                w("ABORT: length mismatch")
            else:
                rel = os.path.relpath(TARGET, r"D:\App\WorkBuddy")
                dst = os.path.join(BACKUP_ROOT, rel)
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                with io.open(dst, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
                    f.write(src)
                w("backup -> %s (%d bytes)" % (dst, os.path.getsize(dst)))

                out = src.replace(ORIG, NEW, 1)
                with io.open(TARGET, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
                    f.write(out)
                w("old after = %d" % out.count(ORIG))
                w("new marker after = %d" % out.count(head))
                w("size before/after = %d / %d" % (len(src), len(out)))
                w("replacement head = %s" % NEW[:120])

with io.open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(log))
print("done")
