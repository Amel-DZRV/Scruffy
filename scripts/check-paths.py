#!/usr/bin/env python3
"""Check every `~/.scruffy/plugin/<path>` reference in the plugin's files.

`~/.scruffy/plugin` is the running plugin's root (the SessionStart hook links it), so
`~/.scruffy/plugin/skills/bug/x.md` must exist in this repo as `skills/bug/x.md`.
Templated paths (<…>, *, {…}, $…) are skipped. Prints each unresolved path as
file:line and exits non-zero if any.
"""
import os, re, sys

root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
pat = re.compile(r"(?:~|\$HOME)/\.scruffy/plugin/([^`\s\\\"')]*)")
bad = 0
for d in ["skills", "agents", "shared", "memory-seed", "hooks"]:
    for dp, dirs, fs in os.walk(os.path.join(root, d)):
        dirs[:] = [x for x in dirs if x != "node_modules"]
        for f in fs:
            if not f.endswith((".md", ".sh", ".py", ".mjs", ".json")):
                continue
            p = os.path.join(dp, f)
            for n, line in enumerate(open(p, encoding="utf-8"), 1):
                for m in pat.finditer(line):
                    rest = m.group(1)
                    if any(c in rest for c in "<*{$") or "node_modules" in rest:
                        continue
                    rest = re.split(r"[#§]", rest)[0].rstrip("/:.,;")
                    if not os.path.exists(os.path.join(root, rest)):
                        print(f"{os.path.relpath(p, root)}:{n}: ~/.scruffy/plugin/{m.group(1)}")
                        bad += 1
sys.exit(1 if bad else 0)
