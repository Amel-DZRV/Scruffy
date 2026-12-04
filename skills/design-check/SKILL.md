---
name: design-check
description: Checks a running app's screens against a Claude Design export, read-only. Captures each mock frame's state on a simulator or emulator, measures every component against the mock's own HTML, has a blind judge decide what numbers cannot, sorts each screen into matches, needs fixes, rebuild or not checked, and writes a handoff any builder can act on. Never edits app code. Use on "check the Training tab against the designs", "does this match the mocks", or after a build made somewhere without a simulator.
argument-hint: "<repo path> <export .html> [frames n,n | section <name>] [--platform android|ios|both]"
---

# Scruffy — design check

**Input:** $ARGUMENTS. Missing repo → the session's cwd repo. Missing export → ask for it, once.

Mock frames against the running app, once, and a written list of every difference. This skill **looks and writes down**. It never edits, commits, checks out or pushes anything in the app's repo. Fixing is `/scruffy:design-rebuild <handoff>`.

Every step announces itself in chat as plain text before and after its tool calls.

| Piece | Where |
|---|---|
| Rendering the mock, reading its values | `scripts/mock-extract.mjs` |
| Measuring mock vs app | `scripts/compare.mjs` |
| Device commands, pinning, trees | `references/platforms/android.md`, `references/platforms/ios.md`, and the bug lane's `~/.scruffy/plugin/skills/bug/references/platforms/<platform>.md` |
| State recipe shape | `references/frame-recipe-template.md` |
| The handoff format | `references/handoff.md` |
| The judge | agent `scruffy:design-judge` |
| What was learned | `~/.scruffy/memory/rules.md`; per repo `~/.scruffy/memory/<repo>/frames/`, `accepted/`, `paths/` |

## Why it can be exact

A Claude Design export is HTML, not a picture. Every phone frame is a DOM: a title is 22px Archivo 800 in `#1B1A19` because the computed style says so. `mock-extract.mjs` renders the export in the system Chrome and reads those values out. The app side is read from its accessibility tree (frames, text) and its screenshot (pixels). `compare.mjs` joins the two on visible text and measures every pair.

| Who | Checks | Can it be wrong? |
|---|---|---|
| `compare.mjs` | position, spacing, glyph size, text and fill colour, container edges and insets, a backdrop behind text, copy differences | only on bad input; same input, same numbers. A number can still be misread, which is why the judge opens every crop |
| `scruffy:design-judge` | what numbers cannot see: icon identity, radius, border, shadow, font family, weight, clipping, truncation; and whether a failing number is a defect or the app's data | yes, so it runs in a fresh context, defaults to FAIL, and can only call a measurement data or `suspect_measurement` with a crop to point at |

## The dossier

`$SCRUFFY_TICKETS/<key>/`, default `~/Projects/tickets/<key>/`, `<key>` = `check-<repo>-<scope>` (kebab-case, e.g. `check-relentless-training`). `mkdir -p` it at step 1. If `state.md` exists, read it, say where the run stopped and continue from there.

```
<key>/
  state.md      repo, sha, export, platforms, device ids, pre-pin values, pin values, tolerances, step
  evidence/     rounds/1/<platform>/f<frame>/  mock.png, mock.nodes.json, app.png, app.tree.*, fingerprint.txt,
                findings.json, findings.md, crops/, judge.json
                ledger.json
  handoff/      the product (references/handoff.md)
```

This skill never writes `evidence/audit.active`, so design-rebuild's goal hook never fires for a check.

## Step 1 — Preflight

- **Scripts.** `test -d ~/.scruffy/plugin/skills/design-check/node_modules || npm ci --prefix ~/.scruffy/plugin/skills/design-check`. No browser download: it drives the system Chrome (`SCREEN_AUDIT_BROWSER` overrides).
- **Repo.** Record `repo_path`, its current branch and `git rev-parse HEAD` in `state.md`. `repo:` is the repo's directory name, lower-case (`Relentless_V2` → `relentless_v2`), unless `~/.scruffy/memory/` already has a folder for it under another name; use that one.
- **Device.** Per the platform file: find or boot it, record its ids. **Record every value you are about to change** (density, appearance, demo mode, status bar) in `state.md` first. Pin it to the mock: the mock's width in dp or pt, light or dark per frame, demo status bar. `compare.mjs` refuses a width more than 0.5 dp off the mock's, so pinning is not optional.
- **The app runs the code being checked.** A dev build attached to the dev server, started from `repo_path`. Note in `state.md` whether there is uncommitted work: the check is of the working tree as it is, and the handoff says so.
- **Process failure** — no device, the app will not launch, no Chrome — ends the run `blocked`: `blocked.md` names the command and its output. No retry loop.

## Step 2 — Map frames to states

`node ~/.scruffy/plugin/skills/design-check/scripts/mock-extract.mjs <export> --list` prints every frame: index, section, theme, size, label. Take the ones in scope (frames given, a section, or ask which section once if the export has more than 12 frames and none were given). The mock is 375 wide whatever `--list` prints (it counts the phone's 1 px border).

For each frame, a **state recipe** in `~/.scruffy/memory/<repo>/frames/<export-slug>.md` (shape: `references/frame-recipe-template.md`): the route (a deep link where the router has one, else a recorded path from `~/.scruffy/memory/<repo>/paths/`), taps after it, the data the frame assumes and how this device gets it, the theme. Recipes that exist are replayed; missing ones are written now, from the router, the mock and the repo's seed tooling if it has any (Relentless: `tools/audit-seeds/`). The `### Expect` section of the template is for design-rebuild's behaviour notes; this skill leaves it alone.

Waivers: `~/.scruffy/memory/<repo>/accepted/<export-slug>.md` (format in `references/handoff.md` §Waivers). Read it now; it is copied into `evidence/accepted.md` for the judge.

## Step 3 — The one stop

One message, everything at once, a recommended answer beside each:

- **Frames whose state cannot be reached** — per frame: a seed, permission to create the data through the UI (it changes the device's data, never code), or skip the frame (`not checked`).
- **Differences that look deliberate** — known before capture only when the recipe or an earlier handoff names them (the app has a tab bar with icons; the mock has text only). Fix, or waive.
- **Mock vs spec conflicts** already visible (the mock's tab says "You", the spec says "Settings").

Waivers Amel gives are written to `~/.scruffy/memory/<repo>/accepted/<export-slug>.md` and committed in `~/.scruffy/memory` (`git -C ~/.scruffy/memory add -A && git -C ~/.scruffy/memory commit -m "<repo>: waivers from <key>"`). Only his answers write that file.

Nothing to ask → say so in one line and continue. After this step nothing asks anyone anything; a question found later becomes a `not checked` row or a `Decisions needed` line in the handoff.

## Step 4 — Capture, compare, judge

One round, every frame in scope, every platform in scope. One directory each: `evidence/rounds/1/<platform>/f<frame>/`.

1. `fingerprint.txt` — `node ~/.scruffy/plugin/skills/design-rebuild/scripts/audit-check.mjs --fingerprint <repo_path>`, written **before** the capture.
2. **Mock:** `mock-extract.mjs <export> --frame <n> --scale <device px per dp> --out <dir>` → `mock.png`, `mock.nodes.json`.
3. **App:** replay the frame's recipe; wait for a stable tree (two dumps one second apart, identical); then `app.png` and the tree, **unconverted**: Android — mobile-mcp's element list pasted verbatim into `app.tree.txt`, or uiautomator XML; iOS — `axe describe-ui --udid <UDID> > app.tree.axe.json`. A recipe that no longer replays → mark it `stale: <step>` in the recipe file, the frame is `not checked`.
4. **Compare:** `node ~/.scruffy/plugin/skills/design-check/scripts/compare.mjs --mock <dir> --app-png <dir>/app.png --app-tree <dir>/app.tree.* --scale <s> --out <dir>` → `findings.json`, `findings.md`, `crops/`. Exit 2 is a process failure for that frame (`not checked`, with the message), never a finding. Default tolerances; record them in `state.md`.
5. **Judge:** one `scruffy:design-judge` per frame, at most three at a time, with the packet its file lists: `dir`, `frame` (label and note verbatim), `rules` (the export README's product rules and its supersession lines, plus decisions in the recipe), `state` (what the recipe put on screen and what the mock assumes), `accepted`. Nothing else: not your notes, not your opinion of the screen. It writes `judge.json`.
6. **Ledger:** `evidence/ledger.json` in the shape `~/.scruffy/plugin/skills/design-rebuild/SKILL.md` §The ledger shows, one row per component in `findings.json` plus one per judge `extra`. Status is copied from `judge.json`; you do not decide it. `functional` is `{ "status": "NA" }` on every row: this skill does not probe behaviour.

Read every `suspect_measurement` against its crop before anything else. A number the crop contradicts is a measurement fault: it goes in the handoff under `Not checked` with the crop, and a note in `skill-notes.md` naming the `compare.mjs` check, so the script can be fixed later. It is never a difference for a builder to chase.

## Step 5 — Sort each screen

Per frame, from the ledger:

| Sorting | When |
|---|---|
| `not checked` | the frame was skipped, its recipe went stale, the capture or compare failed, or a `suspect_measurement` is unresolved on it |
| `rebuild` | the capture is plainly not the screen drawn, or at least a third of the frame's mock components are `matched: false` in `findings.json` (`NOT FOUND in app`, not `OFF SCREEN`) and the judge did not call them `DATA`. A screen that is mostly missing is rebuilt from the mock's source, not patched row by row |
| `needs fixes` | anything else with a `FAIL` row not fully covered by waivers |
| `matches` | every row `PASS`, `DATA` or `WAIVED` |

`not checked` never counts as matching, and a frame is never compared against whatever the app happened to show instead.

## Step 6 — Hand off

1. **Locate the code** for every failing row: grep the visible string in the repo (in an i18n'd app it is a translation value; grep its key next); the component that renders it is the location. Reading only. Not found → `not located`.
2. **Write `handoff/`** per `references/handoff.md`: `HANDOFF.md`, `ledger.json` (a copy), `images/` (each frame's `mock.png`, `app.png` and its failing rows' crops), `accepted.md` (a copy of the waivers in force).
3. **Restore the device** to the values recorded in step 1, whatever the ending.
4. **Report in chat:** the summary table from `HANDOFF.md`, the handoff path, and the next command: `/scruffy:design-rebuild <handoff path>`.

The run ends at `check done` (or `blocked`). Write it to `state.md`.

## What this does not do

- **Edit the app**, its branches or its config. The only writes outside the dossier are recipes, waivers Amel gave, and recorded paths, all under `~/.scruffy/memory/`.
- **Judge the design.** A mock that breaks its own design system or the spec is a `Decisions needed` line naming both.
- **Pixel-diff** the mock against the app. Measured properties are the gate; pixels are the evidence.
- **Probe behaviour.** Taps are for reaching a state, never for testing what a control does.
- **Invent state.** A frame whose data cannot be reached is `not checked`, named, with the reason.
