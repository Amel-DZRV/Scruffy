# Scruffy as a plugin, plus design-check and design-rebuild

Date: 2026-12-04. Status: approved in conversation; Amel asked for it to be built with the remaining calls made by Claude and reported.

## Why

1. **One name, one install.** Today Scruffy's skills are symlinked one by one into `~/.claude/skills/`, the agents are copied by hand, and the installed set has drifted: links to `bug-eater`, `feature-dev` and `screen-audit` that no longer exist, and the design lane's `developer` and `design-qa` agents never copied. A Claude Code plugin installs skills, agents and hooks together and names every skill `/scruffy:<skill>`.
2. **Nobody checks UI built where no simulator runs.** Claude Code on the web builds screens it cannot see. The Relentless Training tab is the live case. A check that captures the real app on a simulator, compares it with the Claude Design mock and writes down every difference closes that gap, whoever built the code.

## Goals

- Scruffy is a plugin named `scruffy`; every skill is `/scruffy:<folder>`.
- What Scruffy learns (rules, recipes, paths, voice, frame recipes, waivers, role memory) lives outside the plugin and survives every plugin update.
- `/scruffy:design-check` — reads only. Mock vs simulator, every difference measured and judged, one handoff a builder can act on without Scruffy context.
- `/scruffy:design-rebuild <handoff>` — fixes what a handoff lists, re-checks with design-check after each round, ends in a draft PR.

## Non-goals

- Changing what the bug, feature, review and design lanes do. They are moved and re-pathed, not redesigned.
- Functional probes (tapping and checking behaviour). screen-audit had them; design-check is visual only. Behaviour is the tests' and the feature lane's job.
- Wiring the `design` lane to call design-check. Possible later; not now.
- Pixel diffs between mock and app.

## Anti-goals (a failure even if it works)

- design-check edits app code, commits, or pushes. It may write only under its dossier and Scruffy memory.
- A waiver is written that Amel did not give.
- Memory written during a run is lost when the plugin updates.
- A screen that could not be reached is reported as matching, or compared against whatever the app happened to show.

## Approaches considered

**Plugin memory location**
- *Keep memory inside the plugin* — lost on every update because an installed plugin is a cache copy. Rejected.
- *`${CLAUDE_PLUGIN_DATA}`* — survives updates but is tied to the install id and not a git repo. Rejected.
- **`~/.scruffy/memory/`, its own git repo** (chosen). Fixed path, readable from skills and agents alike, committable.

**design-check engine** (Amel picked 1)
1. **Port screen-audit's audit-only mode** (chosen): `mock-extract.mjs` reads exact values out of the Claude Design HTML, `compare.mjs` measures them against the accessibility tree and pixels, the blind `design-judge` decides what numbers cannot, frame recipes plus seeds reach each state without app edits, `accepted.md` keeps waivers. Ran for real on Relentless Training and Nutrition (up to 11 rounds per frame). Bigger; Android-first, iOS partly run.
2. Lift the design lane's capture and `design-qa` (side-by-side picture judgement, needs an in-app state harness). Simpler, never run, less exact. Not chosen.

**design-rebuild** (Amel picked a separate skill) rather than a mode of `design`: fixing listed differences does not need intake, foundation or pilot, and a separate name says which one you are calling.

## The plugin

```
Scruffy/                         (repo root = plugin root = marketplace root)
  .claude-plugin/plugin.json      {"name": "scruffy", ...}
  .claude-plugin/marketplace.json {"name": "scruffy", "plugins": [{"name": "scruffy", "source": "./"}]}
  skills/
    take/            (was scruffy/)          the dispatcher
    bug/             (was scruffy-bug/)
    feature/         (was scruffy-feature/)
    review/          (was scruffy-review/)
    design/          (was scruffy-design/)
    verification/
    design-check/    new
    design-rebuild/  new
  agents/           + design-judge.md (restored), developer, design-qa, ... unchanged names
  hooks/hooks.json  SessionStart → hooks/session-start.sh
  shared/           read-only instructions, unchanged
  memory-seed/      templates and READMEs copied into ~/.scruffy/memory on first run
  scripts/          install.sh (migration), selfcheck.sh, check-paths.py
```

- **Dispatcher name: `take`** (Claude's call) — `/scruffy:take <ticket>` reads as "Scruffy, take this". The lanes keep their `disable-model-invocation: true`; they stay entered through `take`, but are also directly callable.
- **Paths.** Two stable roots, refreshed by the plugin's SessionStart hook every session:
  - `~/.scruffy/plugin` → a symlink to the running plugin's root (`${CLAUDE_PLUGIN_ROOT}`), so scripts, agents and absolute references have one path whatever the cache version or a `--plugin-dir` dev checkout.
  - `~/.scruffy/memory/` → created from `memory-seed/` when absent, `git init`ed.
  - Every cross-skill reference becomes absolute: `../shared/…` → `~/.scruffy/plugin/shared/…`, `../scruffy-bug/…` → `~/.scruffy/plugin/skills/bug/…`, `~/.claude/skills/<lane>/…` → `~/.scruffy/plugin/skills/<lane>/…`, `../memory/…` → `~/.scruffy/memory/…`. Why not `${CLAUDE_PLUGIN_ROOT}`: Claude Code substitutes it only in SKILL.md and agent bodies, not in the reference files a skill reads later nor in Bash, and relative `../` paths break once skills sit under `skills/`. A skill's references to its own `references/…` and `scripts/…` stay relative.
  - Agents ship in the plugin and are dispatched as `scruffy:<agent>`. A same-named file in `~/.claude/agents/` outranks the plugin's, so the migration removes the old copies.
  - The feature lane's role memory `scruffy-feature/memory/global/` moves to `~/.scruffy/memory/roles/` (it is written by the council).
- **Install.** `scripts/install.sh` becomes a one-time migration: remove the old symlinks under `~/.claude/skills/` and the copied Scruffy agents under `~/.claude/agents/` (so they cannot shadow the plugin's), move the repo's current memory into `~/.scruffy/memory/` (never overwriting a file already there), then print the two commands: `/plugin marketplace add Amel-DZRV/Scruffy` (or the local path) and `/plugin install scruffy@scruffy`. For working on Scruffy itself: `claude --plugin-dir ~/Projects/Scruffy`.
- **Marketplace.** The Scruffy repo is its own marketplace (Claude's call): no edits to `claude-code-auto-handoff`, and adding it to `amel-mods` later is one entry. On this Mac it is added by local path (`claude plugin marketplace add ~/Projects/Scruffy`): a relative-path plugin in a local marketplace loads in place, so edits to the repo apply at the next session or `/reload-plugins`, exactly like the old symlinks. Another machine adds `Amel-DZRV/Scruffy` from GitHub and gets a cache copy.

## design-check

`/scruffy:design-check <repo> <export.html> [frames | section] [--platform android|ios|both]`

Ported from `Relentless_V2/tools/screen-audit/` (the newest copy): `scripts/mock-extract.mjs`, `scripts/compare.mjs`, platform references, frame template, `agents/design-judge.md`. Dropped: fix mode, probes, the Stop hook (all three either move to design-rebuild or are out of scope).

Steps:

1. **Preflight.** Device(s), Node scripts installed (`npm ci` inside the skill folder when `node_modules` is missing: ES module imports resolve only from the script's own directory upward, so a separate folder would need a loader; an update costs one reinstall), system Chrome found, device pinned to the mock width, every pre-pin value recorded so it can be restored. A failure ends the run `blocked`, naming the command.
2. **Map frames to states.** `mock-extract --list`; for each frame in scope a state recipe in `~/.scruffy/memory/<repo>/frames/<export-slug>.md` (route, taps, seed, theme). Existing recipes replay; missing ones are proposed.
3. **The one stop — intake gate.** Unreachable states (seed, create through the UI, or skip), deviations that may be deliberate (fix or waive). Asked once, with a recommended answer per item. Nothing after this asks.
4. **One round.** Per frame: fingerprint, mock extract, recipe replay, capture + tree, `compare.mjs`, one `design-judge` (max 3 in parallel). The ledger is built from `judge.json`, never from the main thread's opinion.
5. **Sort each screen** (Claude's rule):
   - `matches` — every row PASS, DATA or WAIVED.
   - `rebuild` — the screen is not found in the app, or at least a third of its mock components are `NOT FOUND` / structurally different (missing, extra, wrong order) per the judge.
   - `needs fixes` — anything else with an unwaived FAIL.
   - `not checked` — state unreachable, capture failed, or suspect measurement unresolved; never counted as matches.
6. **Write the handoff** (below), restore the device, end at `check done`.

**Read-only guarantee.** design-check never edits, commits or checks out anything in the app repo. It reads source only to locate the code a difference lives in (grep the visible string). Seeds that change the device database are allowed only when the gate allowed them; they are device state, not code.

### The handoff

`~/Projects/tickets/check-<repo>-<scope>/handoff/`:

```
HANDOFF.md          the document a builder reads; self-contained
ledger.json         the machine-readable rows (design-rebuild reads this)
images/<frame>/     mock.png, app.png, crops/c<id>.png (mock left, app right)
```

`HANDOFF.md`: header (repo, SHA checked, export, device, date), a summary table (screen → sorting, counts), then per screen, worst first, one line per difference in the design lane's gap format:

```
- [blocker|major|minor] <category> — <where on screen> — design: <value> — build: <value> — fix: <one imperative line> — code: <file:line or "not located"> — row: <key> — crop: images/f4/crops/c24.png
```

Then `Waived` (what `accepted.md` covers, so a builder does not "fix" it), `Not checked` (with reasons), `Decisions needed` (mock contradicts tokens/spec), and `Rules for the builder`: fix to the theme token, never a literal; one component per commit; never touch DATA, waived or suspect rows.

### Waivers

`~/.scruffy/memory/<repo>/accepted/<export-slug>.md`, in screen-audit's format (`- <key>` or `- <key> :: <prop>`). Written only from Amel's gate answers. Persisting per repo and export means accepted differences do not return every run.

## design-rebuild

`/scruffy:design-rebuild <handoff dir> [--screens a,b]`

1. **Read the handoff.** `Decisions needed` items are asked once, together, with recommendations; nothing else asks.
2. **Branch.** A worktree on `design-rebuild/<scope>` from the repo's default branch (or the branch the check ran on), per `shared/orchestration.md`.
3. **Fix.** One `developer` agent per screen (parallel, own worktree each), memo = that screen's handoff section verbatim. `rebuild` screens get the export's frame source as the reference and rebuild the screen; `needs fixes` screens fix row by row, smallest blast radius first. The rules from the handoff apply. The developer never grades its own work.
4. **Re-check.** Merge, rebuild if native code changed, run design-check's round (steps 4–5) on every frame in scope on the new fingerprint, and write a new handoff. A row that fails three rounds after a fix aimed at it → `BLOCKED` with what was tried. The goal hook (`audit-check.mjs`, from screen-audit) blocks stopping while rows are unmet.
5. **Hand off.** The repo's own checks, then a draft PR whose body is the final handoff summary with before/after crops. Never merges.

## Constraints

- macOS host now; Android and iOS simulators. Android paths came from a Windows run; the first Mac Android run verifies them.
- Node 20+, system Chrome (no browser download).
- `compare.mjs` refuses a device width more than 0.5 dp from the mock's: device pinning is mandatory.

## Left to the builder

- Exact wording of the skill files, as long as the steps and rules above hold.
- How selfcheck asserts the new layout.
- Whether `audit-check.mjs` needs changes beyond dropping probe checks.
