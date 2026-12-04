---
name: design-rebuild
description: Fixes what a design-check handoff lists until the app matches the Claude Design mock. Developer agents fix or rebuild each screen on a branch, design-check's capture, compare and blind judge re-verify every frame after each round, and a goal hook keeps the run going until every row passes, is waived, or is blocked on budget. Ends in a draft PR. Use with "/scruffy:design-rebuild <handoff folder>".
argument-hint: "<design-check handoff folder> [--screens f4,f7] [--platform android|ios|both]"
disable-model-invocation: true
hooks:
  Stop:
    - hooks:
        - type: command
          command: "node \"$HOME/.scruffy/plugin/skills/design-rebuild/scripts/audit-check.mjs\""
---

# Scruffy — design rebuild

**Input:** $ARGUMENTS. The first argument is a `handoff/` folder written by `/scruffy:design-check`. Without one, stop and say to run the check first.

The handoff says what is wrong. This skill fixes it, proves it with the same measurements that found it, and opens a draft PR. **The model that edits the code never grades it**: developers fix, `scruffy:design-judge` judges, and the Stop hook trusts neither.

Every step announces itself in chat before and after its tool calls. During the loop, start each turn with the round and the count:

```
▶ rebuild-relentless-training · Round 2 — 6 frames, 41 rows: 33 pass, 5 fail, 3 data
```

| Piece | Where |
|---|---|
| Capture, compare, judge, sort | `~/.scruffy/plugin/skills/design-check/SKILL.md` steps 1, 4 and 5 |
| The handoff format | `~/.scruffy/plugin/skills/design-check/references/handoff.md` |
| Team Lead mechanics, worktrees, developers, agent names | `~/.scruffy/plugin/shared/orchestration.md` |
| PR mechanics | `~/.scruffy/plugin/shared/pr.md` |
| Goal hook | `scripts/audit-check.mjs` (self-test: `node scripts/audit-check.selftest.mjs`) |
| What was learned | `~/.scruffy/memory/rules.md`, `~/.scruffy/memory/<repo>/` |

## The dossier

`~/Projects/tickets/rebuild-<repo>-<scope>/`, the scope copied from the handoff's check key. If `state.md` exists, read it, say where the run stopped, continue from there.

```
rebuild-<repo>-<scope>/
  state.md      handoff path, repo_path, worktree, branch, base sha, device, pins, round, step
  evidence/     ledger.json, accepted.md, rounds/<n>/<platform>/f<frame>/…, audit.active | audit.met | audit.blocked, audit.fixing
  handoff/      the handoff as it stands after the latest round (same format as the check's)
  report.md     the product: per frame, mock | before | after
```

## The ledger

`evidence/ledger.json`, the shape the hook reads. design-check writes the same shape.

```json
{ "repo": "<absolute path of the checkout being fixed — the worktree>", "export": "<export .html>", "platforms": ["ios"], "budget": 3,
  "frames": [{ "platform": "ios", "frame": 4, "round": 2 }],
  "rows": [{ "key": "ios.f4.c24", "platform": "ios", "frame": 4, "mockId": 24, "name": "Tab bar",
             "visual": { "status": "FAIL", "round": 2 },
             "functional": { "status": "NA" },
             "attempts": 1, "reason": "" }] }
```

`visual`: `PASS | FAIL | DATA | WAIVED | BLOCKED`, copied from `judge.json`. `functional` is always `NA`: this lane does not probe behaviour. App-only rows (the judge's `extra`) carry no `mockId`, `"type": "extra"`, `"text"`, and the key `<platform>.f<n>.x-<slug>`. A backdrop component is `1000 + <mock node id>`.

## Step 1 — Read the handoff

- `ledger.json` and `HANDOFF.md`. In scope: frames sorted `needs fixes` or `rebuild`, narrowed by `--screens`. `matches` frames stay in every re-check (a fix can break them); `not checked` frames stay out and are listed in the PR as not checked.
- **`Decisions needed`** lines: ask them now, one message, a recommended answer beside each (fix to X, waive, or leave the frame out). Answers that waive go to `~/.scruffy/memory/<repo>/accepted/<export-slug>.md` and are committed there. This is the only question this lane asks.
- Read the repo's `CLAUDE.md`, theme file, lint and format hooks.

## Step 2 — Branch

Per `shared/orchestration.md` §Track worktrees: a worktree on `design-rebuild/<scope>` from the SHA the check ran on. Record `worktree:`, `branch:` and `base:` in `state.md`. The app is run **from the worktree**: the dev server started there, a native rebuild when native code or dependencies change. Copy the waivers file to `evidence/accepted.md`. Device: claim and pin it as design-check step 1 does, recording the pre-pin values.

## Step 3 — Baseline round

Round 1 is design-check steps 4 and 5 on the worktree, every frame in scope plus the `matches` frames, into this dossier's `evidence/rounds/1/`. It is not copied from the handoff: the handoff's numbers came from another checkout and another fingerprint. Write `ledger.json`, then `evidence/audit.active` as the last act of round 1. From here the Stop hook will not let the turn end until every row is met.

## Step 4 — Fix

Before dispatching, write `evidence/audit.fixing` (empty): while it is under 30 minutes old the hook stays quiet for this dossier. Remove it when the developers have reported, before the next round's capture.

One `scruffy:developer` per frame with a `FAIL` row, in its own track worktree, all dispatched together. Its memo, verbatim:

- the frame's section of the latest `handoff/HANDOFF.md` and its crops
- the `Rules for the builder` from the handoff
- `rebuild` frames: the mock frame's source files in the export, read-only, and "rebuild this screen from the source using the app's theme and shared components; keep its route and its data wiring"
- `needs fixes` frames: "fix the rows listed, smallest blast radius first — a colour before a layout, a leaf before a container"

Developers never capture, never judge, never touch the device.

- **Find the code from the screen**, not from a guess: the handoff's `code:` location, else grep the visible string.
- **Fix to the token, never the literal.** No token holds the value → the row goes to `Decisions needed`, not a hardcoded value.
- **One component per commit**, the row key in the message.
- **Shared code is shared.** With `--platform both`, a fix is done when both platforms' rows pass; a platform-only fix goes behind the stack's platform switch with a one-line reason.
- **Never fix** a row the judge called data, a `suspect_measurement`, or a waived property. Never edit the mock. Never loosen a tolerance.

Merge the tracks into the run branch per `shared/orchestration.md` §Integration, one `scruffy:step-reviewer` over the round's diff, then reload or rebuild.

## Step 5 — Re-check

The next round: design-check steps 4 and 5, every frame in the ledger, on the new fingerprint. Update `ledger.json` from the new `judge.json` files and write the new `handoff/`. Every edit changes the fingerprint and makes every earlier PASS stale: the round after the last fix re-verifies everything, so a fix that moved a neighbour shows up as that neighbour failing.

A row that fails three rounds after a fix aimed at it → `BLOCKED` with `attempts` at the budget and what was tried as `reason`. The others carry on. Back to step 4 while the hook names unmet rows.

**Process failures** — dev server gone, device dead, build broken — get one restore attempt, then `evidence/audit.blocked` and `blocked.md` naming the command. The hook lets the turn end; whatever is finished is still handed off.

## Step 6 — Hand off

When the hook passes (`audit.met` exists):

- Every `[DEBUG-*]` probe gone, verified by reading the diff.
- The repo's own checks, against the base: no new failures.
- `report.md`: per frame, mock | before | after crops (before from the handoff's images, after from the last round), each row's status, the commit for each fix. WAIVED rows quote the reason; BLOCKED rows say what was tried; not-checked frames are listed.
- Draft PR per `shared/pr.md`, `report.md` as its body, the after captures attached. Never merges.
- **Restore the device** to the recorded pre-pin values.
- In chat: the PR URL, the counts, and what is BLOCKED or still needs a decision.

## What this does not do

- Decide the design. A mock that contradicts its design system or the spec is a decision for Amel, asked at step 1 or listed in the PR.
- Probe behaviour, or change behaviour beyond what a rebuilt screen needs to keep its route and data.
- Merge.
