# The handoff

What design-check produces and design-rebuild consumes. Written for **any** builder: Claude on the web, a developer agent, a person. A reader with only this folder and the repo can act on every line. No Scruffy context assumed.

```
handoff/
  HANDOFF.md          the document
  ledger.json         the rows, machine-readable (design-rebuild reads this, not the prose)
  accepted.md         the waivers in force for this export
  images/f<frame>/    mock.png, app.png, crops/c<id>.png (mock left, app right) for each failing row
```

## HANDOFF.md

```markdown
# Design check: <app> / <scope>

| | |
|---|---|
| Repo | <repo_path> @ <sha> on <branch> (<clean | uncommitted changes were included>) |
| Design | <export path>, frames <list> |
| Device | <platform>, <device>, <os>, pinned to <w> dp, scale <s> |
| Checked | <YYYY-MM-DD> by /scruffy:design-check |

## Summary

| Screen | Frame | Sorting | Blocker | Major | Minor | Waived |
|---|---|---|---|---|---|---|
| <label> | f<n> | rebuild / needs fixes / matches / not checked | n | n | n | n |

<one sentence: how many screens match, how many need work, how many could not be checked>

## Rules for the builder

- Fix to the theme's token, never a literal. The mock's `#4A3A86` has a name in the theme; no token holds the value → leave it, it is listed under Decisions needed.
- One component per commit; the commit message names the row key (`android.f4.c24`).
- Do not change anything listed under Waived, anything marked data, or anything under Not checked.
- Do not edit the design export.
- A `rebuild` screen is rebuilt from the mock frame's own source (`<export dir>/<file>`), using the app's existing theme and shared components.

## <Screen label> (f<n>) — <sorting>

![mock](images/f<n>/mock.png) ![app](images/f<n>/app.png)

- [blocker|major|minor] <category> — <where on the screen> — design: <value> — build: <value> — fix: <one imperative line> — code: <file:line | not located> — row: <key> — crop: images/f<n>/crops/c<id>.png

(one section per screen, `rebuild` first, then `needs fixes`; `matches` screens get one line each at the end)

## Waived

- <key> :: <prop> — <Amel's reason, from accepted.md>

## Not checked

- f<n> <label> — <why: unreachable state | recipe stale at <step> | capture failed: <message> | suspect measurement: <prop>, crop <path>>

## Decisions needed

- <the conflict, both sides named: mock says X, spec / tokens say Y>
```

## A difference line

- **Severity.** `blocker`: missing, extra, wrong content, broken layout, wrong screen. `major`: what a designer would flag at a glance — off-token colour, wrong weight or size, spacing off by more than about 2 dp, wrong radius, wrong icon. `minor`: within about 2 dp, or only visible when measuring. Map from the judge: a `NOT FOUND` component or an `extra` that is not data → `blocker`; a failing measurement over twice its tolerance or a judge-named visual property → `major`; anything else failing → `minor`.
- **Category**, one of: structure, layout, spacing, typography, colour, content, component state.
- **Where** is a place a person finds without the file open: "retry button, below the message", not a component name.
- **design** and **build** are the same kind of thing: two numbers from `findings.md` (`gap 16 dp` / `gap 12 dp`), or two descriptions from the judge ("text-only tabs" / "icon above each label"). Never "looks off". A number appears only if `findings.md` printed it.
- **fix** says what to change, not how to code it.
- **row** is the ledger key; **crop** is the image a reviewer opens.
- One difference, one line. A structural cause and the measurements it `covers` are one line, the cause's.

No praise, no summary of what matches beyond the summary table, no behaviour findings.

## Waivers

`~/.scruffy/memory/<repo>/accepted/<export-slug>.md`, one line per waiver, Amel's decisions only:

- `- <key>` waives the whole row (anything after the key is a comment)
- `- <key> :: <prop substring>` waives one property: a case-insensitive substring of the measurement as `findings.md` prints it, or of the judge's `failing[].prop`
- a `# reason` line above a block says why

Prefer property waivers: decisions are per property (fix the fill, waive the icons). A waiver never hides the rest of its row.
