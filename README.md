# Scruffy

Scruffy takes bugs and features, in repos you don't own, to a draft PR with proof. One entry point, `/scruffy:take`: hand it a ticket, an issue, a PR, a Slack thread or plain text. It classifies each item, interviews you once for what only a human can supply, then runs the bug lane or the feature lane. Bugs get a cause, a red test that fails on exactly what was reported, a fix and a proof block. Features get a spec, a plan you approve, and a built, verified branch. The third lane, `/scruffy:take review <pr>`, reviews someone else's PR: two blind reviewers on different models, a red-green test check when it applies, a judge that checks every finding against the code, then drafts in your voice, posted only on your go. The fourth, `/scruffy:take design <handoff>`, implements a finished Claude Design handoff into an app of your own: every state is built, captured on a device, compared with the rendered design, and handed to you on a review page to approve or decline.

Scruffy is a Claude Code plugin named `scruffy`, so every skill is typed `/scruffy:<skill>`.

| Skill | Owns |
|---|---|
| `/scruffy:take` | The dispatcher. Intake, bug-or-feature classification, the interview, the hand-off to a lane, and `watch` mode for PRs already open |
| `/scruffy:bug` | The bug lane: preflight, dossier, clustering, the budget, then per bug: gather, already dead?, reproduce, investigate, red test, propose, fix, verify, clean up, draft PR. Then the final report, the ledger and learning |
| `/scruffy:feature` | The feature lane (formerly Taimi): a team of roles that specs, plans, builds and reviews a feature, with a council mechanism for decisions |
| `/scruffy:review` | The review lane: Opus 5.5 and GPT-6.1 Sol review blind (Fable 5.1 when there is no GPT), the red-green test check on codeless and shared-code PRs, a Sonnet 5.5 judge, follow-up questions, drafts, posting on go, and learning from your edits |
| `/scruffy:design` | The design lane: builds a finished Claude Design handoff into an app — preflight and a per-project profile, intake against the product document, a serial foundation, a pilot screen, parallel screen developers, a visual QA loop, a draft PR, and a review page whose report drives the fix rounds |
| `/scruffy:design-check` | Read-only. Captures each mock frame's state on a simulator, measures every component against the export's own HTML, has a blind judge decide what numbers cannot, sorts each screen into matches / needs fixes / rebuild / not checked, and writes a handoff any builder can act on |
| `/scruffy:design-rebuild` | Takes a design-check handoff, fixes or rebuilds each screen with developer agents, re-checks with design-check's measurements after every round until every row passes, is waived or is blocked, then opens a draft PR |
| `/scruffy:verification` | Proof. Red tests, the four claims, the proof block. Called by the bug and feature lanes, run standalone on a branch or a diff, or as the red-green test check on someone else's PR |

`bug`, `feature`, `review` and `design` are normally entered through `/scruffy:take`, which writes the dossier they read. `shared/` and `memory-seed/` are not skills.

Agents the skills dispatch, as `scruffy:<agent>`, never called directly:

| Agent | Does |
|---|---|
| `proof-auditor` | Runs the four claims and awards the verdict, in a fresh context with no write tools. The model that wrote a fix never grades it |
| `step-reviewer` | Reviews one implementation step from its two SHAs, with none of the implementer's reasoning |
| `pr-reviewer` | The review lane's reviewer and judge on the no-T3 transport: read-only, in a detached worktree at someone else's PR head |
| `evidence-capturer` | Takes the before/after pair from a simulator or emulator by a recorded path, gated on the accessibility tree and the installed binary's hash |
| `developer` | Implements one track of a plan in its own worktree, from a packet the Team Lead writes |
| `design-qa` | The design lane's judge: compares the rendered design with the device capture for each state of one screen, against a fixed rubric, and returns a gap report |
| `design-judge` | design-check's judge: per component PASS, FAIL or DATA from the measurements and the crops, naming what numbers cannot see. Never sees a diff or a fixer's reasoning |

## Install

```bash
scripts/install.sh       # one-time: removes the old ~/.claude/skills links and agent copies, seeds ~/.scruffy/memory
claude plugin marketplace add ~/Projects/Scruffy
claude plugin install scruffy@scruffy
scripts/selfcheck.sh
```

This repo is the plugin and its own marketplace. Added by local path, the plugin loads **in place**: edits here apply at the next session or `/reload-plugins`. Another machine adds `Amel-DZRV/Scruffy` from GitHub and gets a cached copy. For a one-off session on a checkout: `claude --plugin-dir ~/Projects/Scruffy`.

Two fixed paths, kept true by the plugin's SessionStart hook (`hooks/session-start.sh`):

- `~/.scruffy/plugin` → the running plugin's root. Every cross-skill reference and script path goes through it, because Claude Code substitutes `${CLAUDE_PLUGIN_ROOT}` only in SKILL.md and agent bodies, not in the reference files skills read later or in Bash.
- `~/.scruffy/memory/` → what Scruffy has learned, its own git repo, outside the plugin so an update never touches it. Created from `memory-seed/` on first run; never overwritten.

`brew install cameroncooke/axe/axe` for iOS captures; without it the pair is `ungated` and the verdict caps at REVIEW NEEDED on UI diffs. design-check needs Node 20+ and the system Chrome; its preflight installs its own scripts' dependencies.

`take` registers a Stop hook (`skills/bug/scripts/goal-check.sh`) from its frontmatter, live for the whole `/scruffy:take` run; it drives the bug lane's autonomous phase and does nothing unless a dossier holds `evidence/goal.active`. `design-rebuild` registers its own (`skills/design-rebuild/scripts/audit-check.mjs`), which does nothing unless a dossier holds `evidence/audit.active`. Both need hooks enabled and the folder trusted.

## Use

```
/scruffy:take MOSAIC-3559
/scruffy:take <feature idea> --project <path>
/scruffy:take MOSAIC-3559 MOSAIC-3561 MOSAIC-3570
/scruffy:take watch <pr>
/scruffy:take review <pr>
/scruffy:take design <handoff> --spec <product doc> --project <path>
/scruffy:take design fix <design-review-….zip>
/scruffy:design-check ~/Projects/Relentless_V2 "docs/Design/training-flow/Relentless - Training tab flow.html" --platform ios
/scruffy:design-rebuild ~/Projects/tickets/check-relentless_v2-training/handoff
/scruffy:verification <pr>
```

The dispatcher classifies each item as a bug or a feature. Several bugs at once are taken in together, so two tickets with one root cause become one PR. `watch` monitors a PR you already opened. `review` reviews a PR someone else opened. `design` implements a finished design handoff and ends at a review page; `design fix` takes the report that page downloads. `design-check` looks and writes down, never edits; `design-rebuild` fixes what the handoff lists and proves it with the same measurements.

## The idea

The old shape was: ask a human to look at a simulator and say whether the bug is real, then ask again whether it's fixed. That's two 35-minute builds someone has to be present for, and it's why runs never finished.

The new shape is **a test that fails on exactly what the reporter complained about, then passes.** Plus suite output, snapshot diffs, and before/after captures for anything visual, taken by an agent from a recorded path rather than by you. You read the PR instead of watching the work.

Never claim a thing is verified without output you can point at.

## Design notes

- **Discovery over configuration.** Build system, test command, PR conventions, lint rules, and feedback-loop cost are all read from the repo at run time. The only thing configured is which repo a ticket belongs to, because nothing can infer that.
- **The red test must be watched failing first.** A test written after a fix is the classic way to end up with one that would have passed anyway. Its file is hashed the moment it goes red and re-checked after, so it can't be quietly edited until green.
- **Two stops, batched.** The dispatcher's interview, where everything only a human can supply is asked once, and a choice between two equally correct fixes. Nothing else interrupts.
- **A PR is not the only exit.** `recommend close`, `needs info`, `decision needed`, `blocked` and `deferred` are all real outcomes, and forcing a PR onto a policy question is worse than saying so.
- **The ledger is the health metric.** One row per item, PR outcome backfilled by the *next* run. A workflow grading its own output is the bias this design exists to remove.

## Structure

```
Scruffy/
├── .claude-plugin/               plugin.json (name: scruffy), marketplace.json
├── hooks/                        hooks.json, session-start.sh (links ~/.scruffy/plugin, seeds ~/.scruffy/memory)
├── skills/
│   ├── take/                     the dispatcher: intake → classify → interview → lane; `watch` mode
│   ├── bug/                      the bug lane: SKILL.md, references/, scripts/ (goal-check.sh, watch-tick.sh, pair-diff.py, …)
│   ├── feature/                  the feature lane: roles/, mechanisms/, rules/, scripts/init-project.sh
│   ├── review/                   the review lane: seats.json, references/, scripts/resolve-seats.py
│   ├── design/                   the design lane: references/, assets/review.html, scripts/
│   ├── design-check/             SKILL.md, references/ (handoff, frame recipe template, platforms/), scripts/ (mock-extract.mjs, compare.mjs)
│   ├── design-rebuild/           SKILL.md, scripts/ (audit-check.mjs and its self-test)
│   └── verification/             the proof engine
├── agents/                       proof-auditor, step-reviewer, evidence-capturer, developer, pr-reviewer, design-qa, design-judge
├── shared/                       orchestration.md, pr.md, proof-block.md, learning.md — read by the lanes
├── memory-seed/                  the empty shape of ~/.scruffy/memory: templates, READMEs, role headers
├── scripts/                      install.sh (migration), selfcheck.sh, check-paths.py, test_resolve_seats.py
└── docs/superpowers/             specs and plans, history
```

`~/.scruffy/memory/`, outside the repo:

```
rules.md                          judgment corrections, approved
voice/                            pairs.md, rules.md
roles/<role>.md                   the feature lane's judgment memory per role
<repo>/recipes/, paths/           procedures and recorded navigation
<repo>/frames/<export>.md         design-check's state recipes per mock frame
<repo>/accepted/<export>.md       design-check waivers, Amel's only
```

`docs/superpowers/plans/` and `skills/feature/DESIGN.md` predate the plugin and use the old skill names and paths. They are history and left as written.

## Learning

- **Recipes** (`~/.scruffy/memory/<repo>/recipes/`): how to build, install and capture in a repo, written after a run that worked it out, reused by the next.
- **Paths** (`~/.scruffy/memory/<repo>/paths/`): recorded navigation to a screen, replayed by `evidence-capturer`.
- **Rules** (`~/.scruffy/memory/rules.md`): judgment corrections from you. The skill wins where they conflict. Contract in `shared/learning.md`.
- **Voice** (`~/.scruffy/memory/voice/`): every posted review comment next to its draft, and the voice rules you approved from your edits. Read by `pr-review-comments`.

## Status

The bug lane has run on real tickets. The design lane is written and not yet run. design-check and design-rebuild are ported from the earlier design audit (now in `Relentless_V2/tools/`), which ran on Relentless's Training and Nutrition tabs (Android, part iOS); as Scruffy skills they have not yet run end to end.
