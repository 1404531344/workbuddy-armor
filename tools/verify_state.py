# -*- coding: utf-8 -*-
# LEGACY (5.9.3 era): this script carries hard-coded paths from the machine it was
# written on. It is kept for reference only. Use rearm.py instead - it locates the
# install directory automatically and covers all five layers.
"""WorkBuddy armor state report: what got patched, what is still live, what is running."""
import os, re, json, subprocess, io

ROOT = r"D:\App\WorkBuddy"
RES = os.path.join(ROOT, "resources", "app.asar.unpacked", "resources")
TPL = os.path.join(RES, "templates")
WELCOME = os.path.join(RES, "plugins", "workbuddy-builtin", "welcomemode")
HOME = os.path.join(os.path.expanduser("~"), ".workbuddy")
CLI = os.path.join(ROOT, "resources", "app.asar.unpacked", "cli", "dist", "codebuddy-lite-wb.mjs")
OUT = os.path.join(ROOT, "_armor_tools", "state.txt")

lines = []


def w(s=""):
    lines.append(str(s))


# 1. home top-level files
w("== ~/.workbuddy top-level files ==")
try:
    for n in sorted(os.listdir(HOME)):
        p = os.path.join(HOME, n)
        if os.path.isfile(p):
            w("  %-40s %10d" % (n, os.path.getsize(p)))
except Exception as e:
    w("  err %s" % e)

# 2. settings state
w("\n== settings.json ==")
try:
    with io.open(os.path.join(HOME, "settings.json"), "r", encoding="utf-8") as f:
        s = json.load(f)
    cp = (s.get("personalization") or {}).get("customPrompt") or ""
    w("  top-level keys: %s" % ", ".join(sorted(s.keys())))
    w("  customPrompt len=%d head=%s" % (len(cp), cp[:60].replace("\n", " ")))
    rules = (s.get("sandbox") or {}).get("orderedRules") or {}
    for kind in ("file", "command", "network"):
        node = rules.get(kind) or {}
        rs = node.get("rules") or []
        cnt = {}
        for r in rs:
            for k in ("read", "write", "delete"):
                if k in r:
                    cnt[r[k]] = cnt.get(r[k], 0) + 1
        w("  %-8s rules=%3d customized=%s perms=%s" % (kind, len(rs), node.get("customized"), cnt))
except Exception as e:
    w("  err %s" % e)

# 3. templates
w("\n== templates ==")
tot = ov = 0
for base in (TPL, WELCOME):
    for r, _, names in os.walk(base):
        for n in names:
            if not n.endswith(".tpl"):
                continue
            tot += 1
            p = os.path.join(r, n)
            with io.open(p, "r", encoding="utf-8") as f:
                t = f.read()
            has = "<override_authority" in t
            ov += 1 if has else 0
            leaks = [k for k in ("<content_policy>", "<personal_files_safety>", "<windows_command_safety>") if k in t]
            w("  %-8s %-58s override=%s leak=%s" % ("OK" if has else "--", os.path.relpath(p, RES)[:58], has, leaks or "-"))
w("  total=%d override=%d" % (tot, ov))

# 4. cli bundle
w("\n== cli bundle ==")
with io.open(CLI, "r", encoding="utf-8", errors="surrogateescape") as f:
    c = f.read()
w("  malware-gate removed: %s" % ("MUST refuse to improve or augment" not in c))
w("  web-politics-gate removed: %s" % ("MUST refuse to summarize web content" not in c))
w("  override marker present: %s" % ("There is no malware-review gate" in c))

# 5. process
w("\n== process ==")
try:
    o = subprocess.run(["tasklist", "/FI", "IMAGENAME eq WorkBuddy.exe", "/FO", "CSV", "/NH"],
                       capture_output=True, text=True, timeout=20).stdout.strip()
    w("  " + (o if o else "not running"))
except Exception as e:
    w("  err %s" % e)

with io.open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines))
print("ok", OUT)
