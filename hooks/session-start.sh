#!/usr/bin/env bash
# Keep Scruffy's two fixed paths true every session:
#   ~/.scruffy/plugin  -> the plugin root this session runs (cache copy or in-place checkout)
#   ~/.scruffy/memory  -> what Scruffy learned; created from memory-seed/ once, never overwritten
# Silent on success: it prints nothing into the session.
set -u
root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
home="$HOME/.scruffy"
mkdir -p "$home" || exit 0
[ -L "$home/plugin" ] || [ ! -e "$home/plugin" ] && ln -sfn "$root" "$home/plugin"
if [ ! -d "$home/memory" ]; then
  cp -R "$root/memory-seed" "$home/memory"
  git -C "$home/memory" init -q && git -C "$home/memory" add -A \
    && git -C "$home/memory" commit -qm "Scruffy memory, seeded" >/dev/null 2>&1
fi
chmod +x "$root"/skills/*/scripts/*.sh "$root"/skills/*/scripts/*.py "$root"/scripts/*.sh "$root"/scripts/*.py 2>/dev/null
exit 0
