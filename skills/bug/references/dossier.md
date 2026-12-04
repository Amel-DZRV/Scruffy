# Dossier

One per work item, at `~/Projects/tickets/<KEY>/`.

`<KEY>` is the Jira key, `<repo>-<number>` for GitHub, `ticktick-<taskId>` for a TickTick task, `<slug>-<today>` for pasted text, or `design-<repo>-<feature-slug>` for a design-lane run (its own files are listed in `~/.scruffy/plugin/skills/design/SKILL.md`).

## Files

| File | Holds |
|---|---|
| `state.md` | machine state — step, repo, cost class, device id, red-test command and hash, attempt counters, every stop answer |
| `summary.md` | the one file written for Amel rather than for you |
| `chain.md` | every hypothesis, ranked, with the rejected ones and why they lost |
| `plan.md` | always — the Team Lead's plan, `what / files / criteria / depends on` per step; one step for a one-line fix |
| `evidence/` | every command and its output — including the red test's failure, which is proof and not a log |
| one terminal artifact | `verdict.md`, `memo.md`, `questions.md`, or `blocked.md` |

## `state.md`

Rewritten after every step, so a fresh session resumes instead of re-deriving. **On invocation, read it first.** If it exists, say where you left off and continue from there.

Carries at minimum:

- step, repo, terminal state if reached
- cost class — cheap or expensive — and the test command that established it
- the suite baseline from the parent commit — pass count, any pre-existing failures by name
- claimed device identifier
- the red-test command, its file hash from the moment it was observed red, and the SHA of its test-only commit
- the proof verdict — MERGE-READY / REVIEW NEEDED / PROOF INCOMPLETE — once verification produced one
- **two separate attempt counters** — chain attempts and fix attempts. They do not share a budget
- every stop, its answer, and every assumption made in place of one
- the path file used for captures and its status at dispatch, the mask, and the agent's last status per label

## `summary.md`

**Append one plain-language line at the end of every step, as you go.** Not reconstructed at the end — a crashed run must still leave something readable.

Verdict first:

```markdown
# <KEY> — what happened

**Root cause is:** one or two sentences, no jargon.
**Solution could be:** what you would change, and where.
**Proof:** the command that failed before and passes now, or what is missing.
**Where it stands:** the terminal state, in plain words.

## Steps

1. **Read the ticket** — what it said, and what it left out.
2. **Checked the machine** — what passed, what did not.
3. ...
```

Rules: no renderer jargon, no file paths in the verdict block — those belong in `chain.md`. One line per step. **Say plainly when a step found nothing or failed.** A step that went wrong is the most useful line in the file.

Run `unslop-prose` over it before printing. It is written for a human to read later, so it has to read like one wrote it.

## Ledger

`~/Projects/tickets/LEDGER.md`, one row per item, appended at the end of the run.

| Column | Why |
|---|---|
| date, key, lane, repo, cost class | Lets rates be sliced — trust is rarely uniform across repos. `lane` is `bug`, `feature` or `design`; the column stays so new rows line up with the existing `LEDGER.md` header |
| terminal state | The distribution across the states *is* the health metric |
| stops fired | the dispatcher's interview (`~/.scruffy/plugin/skills/take/references/interview.md`) having to ask on most items means intake is too weak; stop 2 never firing means its trigger is mis-specified |
| **what the fix touched** | same file / same component / another team's code / a shared contract. Pairs with the stop-2 column to tune its trigger from real rows rather than guesses |
| opus escalated, and why | The honest read on whether sonnet is sufficient |
| chain correct? | Filled in after the fact. The most important column |
| **proof verdict** | `MERGE-READY` / `REVIEW NEEDED` / `PROOF INCOMPLETE`, from the PR's proof block |
| **PR outcome** | `approved as-is` / `approved with comments` / `changes requested` / `closed unmerged` |
| **pair outcome** | `accepted` / `replaced` (reviewer or Amel attached a different image) / `requested` (a reviewer asked for a screenshot the PR lacked) / `n/a` (NON-UI). Backfilled with `PR outcome` from the PR's comments and attachments. `requested` on a row whose proof block said `not applicable` is a defect in `ui-touch.sh`'s patterns; `replaced` is a framing lesson for `~/.scruffy/memory/rules.md` |
| **recipe_hits** | steps that followed a recipe |
| **minutes_saved** | Σ (recipe median − actual) over those steps |

**A run never writes its own PR outcome.** The *next* run's dispatcher backfills it (`~/.scruffy/plugin/skills/take/SKILL.md` Setup 1): for every row with a PR link and a blank outcome, `gh pr view <url> --json state,reviewDecision,mergedAt,comments,reviews`. Four lines of bash, no model. A column that never fills makes the whole ledger decorative.

Standalone verification runs write a dossier but **no ledger row** — they produce no stop and no PR, so there is nothing to correlate. PR reviews get their own short log instead; see `verification`.

## What the ledger is for

Amel's bar is: *it will most likely take care of the bug, and have proof of it.* Proof is per-run and already in the PR. "Most likely" is a **rate**, and a rate is invisible from inside one run.

Twenty rows of `approved as-is` is trust as a number. Three consecutive `closed unmerged` means stop and fix the skill.

The proof-verdict column pairs with PR outcome to answer the sharper question: **does `MERGE-READY` predict `approved as-is`?** When it reliably does, approving on the proof block alone is a decision backed by the ledger rather than a leap. A `MERGE-READY` row ending `changes requested` is a defect in the verdict criteria, and worth more attention than any single bug.

The pair-outcome column is what tunes the capture gate: `requested` means the UI detector missed, `replaced` means the capture was of the wrong thing or framed wrong.
