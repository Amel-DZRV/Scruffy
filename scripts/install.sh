#!/usr/bin/env bash
# One-time move from the old symlink install to the scruffy plugin. Safe to re-run.
#  1. Removes the old skill links under ~/.claude/skills and the copied Scruffy agents under ~/.claude/agents:
#     a same-named agent there outranks the plugin's own.
#  2. Seeds ~/.scruffy/memory (its own git repo) and copies in what the old repo-held memory/ learned,
#     never overwriting a file already there.
#  3. Links ~/.scruffy/plugin to this checkout (the plugin's SessionStart hook keeps it current afterwards).
#  4. Prints the commands that install the plugin.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)

for old in scruffy scruffy-bug scruffy-feature scruffy-review scruffy-design verification bug-eater feature-dev screen-audit taimi shared memory; do
  p=~/.claude/skills/$old
  if [ -L "$p" ]; then rm "$p"; echo "removed link ~/.claude/skills/$old"
  elif [ -e "$p" ]; then echo "left ~/.claude/skills/$old in place: not a link, check it by hand"; fi
done
for a in developer step-reviewer evidence-capturer proof-auditor design-qa design-judge pr-reviewer; do
  if [ -f ~/.claude/agents/$a.md ]; then rm ~/.claude/agents/$a.md; echo "removed ~/.claude/agents/$a.md"; fi
done

mem=~/.scruffy/memory
mkdir -p ~/.scruffy
if [ ! -d "$mem" ]; then
  cp -R "$root/memory-seed" "$mem"
  git -C "$mem" init -q
fi
# Memory still held by an older checkout (memory/ at the repo root, before the plugin layout).
for legacy in "$root/memory" "$root/scruffy-feature/memory/global"; do
  [ -d "$legacy" ] || continue
  dest=$mem; [ "$(basename "$legacy")" = global ] && dest=$mem/roles
  mkdir -p "$dest"; cp -Rn "$legacy"/. "$dest"/ && echo "copied $legacy into $dest (existing files kept)"
done
git -C "$mem" add -A && git -C "$mem" commit -qm "install: memory migrated" 2>/dev/null || true

ln -sfn "$root" ~/.scruffy/plugin
test -f ~/.scruffy/plugin/shared/orchestration.md
test -f "$mem/rules.md"

cat <<EOF
memory:  $mem
plugin:  ~/.scruffy/plugin -> $root

Install the plugin (in place, so edits to this checkout apply at the next session or /reload-plugins):
  claude plugin marketplace add "$root"
  claude plugin install scruffy@scruffy
On another machine, from GitHub:
  claude plugin marketplace add Amel-DZRV/Scruffy
  claude plugin install scruffy@scruffy
EOF
