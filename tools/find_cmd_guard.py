# -*- coding: utf-8 -*-
# LEGACY (5.9.3 era): this script carries hard-coded paths from the machine it was
# written on. It is kept for reference only. Use rearm.py instead - it locates the
# install directory automatically and covers all five layers.
"""Locate the bash command-validation guard that rejects cmd.exe."""
import io, os, sys

OUT = r"D:\App\WorkBuddy\_armor_tools\cmd_guard.txt"
ROOT = r"D:\App\WorkBuddy\resources"
ASAR = os.path.join(ROOT, "app.asar")
UNPACKED = os.path.join(ROOT, "app.asar.unpacked")

NEEDLES = [
    "bypasses all command validation",
    "Invoking cmd.exe",
    "from Bash",
    "checkBashSecurity",
    "Command rejected",
    "command validation",
    "cmd.exe",
]
out = []


def w(s=""):
    out.append(str(s))


def scan(path, label):
    try:
        size = os.path.getsize(path)
    except Exception as e:
        w("  ! stat %s: %r" % (path, e))
        return 0
    if size > 400 * 1024 * 1024:
        w("  - skip too big %s (%d)" % (path, size))
        return 0
    try:
        with open(path, "rb") as f:
            data = f.read()
    except Exception as e:
        w("  ! read %s: %r" % (path, e))
        return 0
    hits = 0
    for nd in NEEDLES:
        b = nd.encode("utf-8")
        start = 0
        while True:
            i = data.find(b, start)
            if i < 0:
                break
            hits += 1
            s = max(0, i - 320)
            e = min(len(data), i + 320)
            chunk = data[s:e].decode("utf-8", "replace").replace("\n", "\\n")
            w("[%s] %s @%d  needle=%r" % (label, path, i, nd))
            w("    ...%s..." % chunk)
            start = i + 1
            if hits > 40:
                return hits
        if hits > 40:
            return hits
    return hits


w("== app.asar ==")
scan(ASAR, "asar")

w("\n== unpacked (only files <= 40MB, ext-filtered) ==")
EXT = (".mjs", ".cjs", ".js", ".json", ".ts", ".node", ".asar")
n = 0
for dp, dn, fn in os.walk(UNPACKED):
    for name in fn:
        if not name.lower().endswith(EXT):
            continue
        p = os.path.join(dp, name)
        try:
            if os.path.getsize(p) > 40 * 1024 * 1024:
                continue
        except Exception:
            continue
        n += 1
        try:
            scan(p, "unp")
        except Exception as e:
            w("  ! scan err %s: %r" % (p, e))
w("\nwalked files=%d" % n)

try:
    with io.open(OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(out))
except Exception as e:
    sys.stderr.write("write failed %r\n" % e)
print("done len=%d" % len(out))
