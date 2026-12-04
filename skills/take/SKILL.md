---
name: take
description: Use when handed a Jira key or URL, a GitHub issue or PR URL, a TickTick task, a Slack thread, or plain text describing something broken or something wanted — one item or many. Also on "use scruffy", "scruffy, take this", "scruffy watch <pr>", "scruffy review <pr>" for someone else's PR, and "scruffy design <handoff>" to implement a finished Claude Design handoff. Classifies each item as a bug or a feature, interviews for what is missing, and runs the matching lane to a PR with proof.
argument-hint: "<jira key | url | github url | ticktick task | pasted text> ... [--project <path>] | watch <pr> | review <pr> | design <handoff> [--spec <path>] [--project <path>] | design fix <report.zip>"
hooks:
  Stop:
    - hooks:
        - type: command
          command: "$HOME/.scruffy/plugin/skills/bug/scripts/goal-check.sh"
---

# Scruffy

**Input:** $ARGUMENTS. Empty → take the items from the conversation above. First token `watch` → `references/watch.md` and nothing else in this file. First token `review` → `~/.scruffy/plugin/skills/review/SKILL.md` with the PR URL and `--project` if given, and nothing else in this file. First token `design` → `~/.scruffy/plugin/skills/design/SKILL.md` with the rest of the arguments, and nothing else in this file.

Amel is a cross-platform triage owner on SDUI renderers — Mosaic (DoorDash) and Codeless Components (`doordash/codeless`) — across repos he does not own, and the CEO of his own projects. He approves and comments; he does not type code.

This file decides **which lane** an item takes and gets the lane what it needs from a human. It fixes nothing itself. Every step announces itself in chat as plain text before and after its tool calls, as the lanes do.

## Setup 1 — Read what was learned

`~/.scruffy/plugin/shared/learning.md`, then `~/.scruffy/memory/rules.md`. Past corrections apply before anything else. Recipes load at the end of Setup 4, once the items are routed and the repos are known.

**Ledger backfill.** For every row in `~/Projects/tickets/LEDGER.md` with a PR link and a blank outcome: `gh pr view <url> --json state,reviewDecision,mergedAt,comments,reviews`. Bash, no model. Fill the PR outcome, and read the `comments` and `reviews` bodies for attached images or screenshot requests to fill the pair-outcome column (`~/.scruffy/plugin/skills/bug/references/dossier.md` §Ledger).

**Candidate rules.** Generalize each PR comment new since the last run into a candidate rule per `~/.scruffy/plugin/skills/bug/references/learning.md` — *"three comments since the last run — here is what I would write down."* They ride in the interview message (Setup 7). Amel approves, edits or discards; only what he approves is written to `~/.scruffy/memory/rules.md`. This is the only trigger the correction loop has: a run ends when its PR opens, before he has reviewed it.

## Setup 2 — Intake

`references/intake.md`. Per item, the whole ticket, every comment, every attachment described. Never grep a dump for the value you expect.

## Setup 3 — Classify

Per item, one question: **is something broken, or is something wanted?**

| Signal | Lane |
|---|---|
| A behaviour that used to work, a crash, a visual defect, a mismatch with a spec that already exists | `bug` |
| New behaviour, a new screen, a change to what a component promises, debt to remove | `feature` |
| Someone else's PR handed over to be reviewed | `review` — read `~/.scruffy/plugin/skills/review/SKILL.md` and run it, nothing else in this file |
| A finished design handoff to implement, with a product document behind it | `design` — read `~/.scruffy/plugin/skills/design/SKILL.md` and run it, nothing else in this file. A new screen with no finished design is a `feature` |

Ambiguous → one question in the interview, with your guess and why. A bug wrapped around a feature ("the button is missing" when the button was never built) is a feature; say so in one line.

Bugs cluster across items (one root cause, two symptoms → one chain, one PR) per `~/.scruffy/plugin/skills/bug/SKILL.md` Setup 6. Features never cluster.

## Setup 4 — Route and flag ownership

Repo per `~/.scruffy/plugin/skills/bug/references/repo-routing.md`. A repo the table does not route: `--project <path>` names it, else the repo the session's cwd is in. Then:

```
owned: no   — ios, android, codeless, pedregal, and any repo under a DoorDash / Deliveroo org
owned: yes  — Amel's own projects: a `--project` or cwd repo not under those orgs
```

`owned` switches off Notion, auto-merge, the weekly build and `init-project.sh` in the feature lane, and makes every PR a draft. Hold it for Setup 5, which writes it to `state.md` with `repo:` (the name; `~/.scruffy/memory/<repo>/` keys off it) and `repo_path:` (the checkout's absolute path: the routing table's path, the `codeless` clone the routing table picks, or the `--project` / cwd path).

Then load every `~/.scruffy/memory/<repo>/recipes/*.md` with `status: fresh` for each routed repo, per `~/.scruffy/plugin/shared/learning.md` §Read.

## Setup 5 — Dossier

Create `~/Projects/tickets/<KEY>/` per `~/.scruffy/plugin/skills/bug/references/dossier.md` (both lanes use it), before anything is written to `evidence/`; one dossier per item, before any clustering. Move the staged reporter screenshot into `evidence/` per `references/intake.md`. If `state.md` already exists — a resume after `needs info` or `decision needed` — read it first, say where it left off, and add only what is missing. Never overwrite `interview: closed` or an answered assumption. Otherwise write `state.md` with at least:

```
key: <KEY>
lane: bug | feature
repo: <repo>
repo_path: <absolute path>
owned: yes | no
interview: closed | n/a
assumptions:
  - <what the ticket left out and what you assumed>
```

`interview:` is set to `closed` when Setup 7 ends.

## Setup 6 — Path-file lookup (UI bugs only)

`~/.scruffy/memory/<repo>/paths/<screen>.md` per `~/.scruffy/memory/README-paths.md`. Record `path: fresh | stale | missing` in `state.md`. The interview acts on it.

## Setup 7 — Interview

`references/interview.md`. Bugs: the checklist, the confidence rule, one message, closed once. Features: nothing here beyond a Setup 3 classification question — the feature lane's own touchpoints (ambiguity batch, council disagreements, the go gate) are its interview. The Setup 1 candidate rules ride in the interview message; on a run with no bug items they go to Amel as one message before the hand-off.

## Setup 8 — Hand-off

Read the lane's `SKILL.md` and follow it from its first step. Bug → `~/.scruffy/plugin/skills/bug/SKILL.md`. Feature → `~/.scruffy/plugin/skills/feature/SKILL.md`. The lane reads the dossier and does not re-ask what it answers.

**Mixed batch:** one bug-lane run over every bug item (clustered by its Setup 6), then each feature item in turn, then one close-out for the whole batch.

## Close-out

Once, after every lane run in the batch has ended. Each lane prints its own summary and writes its ledger row with `lane` set; the lanes do not run the retro. Then run the retro in `~/.scruffy/plugin/shared/learning.md` §Write, once, and show Amel any candidate rules — proposed, written only once he approves.
