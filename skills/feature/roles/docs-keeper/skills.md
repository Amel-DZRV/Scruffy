# Docs-Keeper: skills

- Locating every page a decision touches.
- Editing in the page's existing structure.
- Keeping each page's status and last-verified fields current.
- Maintaining the precedence hierarchy (`owned: yes`; on `owned: no` the repo's own docs win over `~/.scruffy/memory/<repo>/`). Notion is less naturally "one doc wins over another" than markdown with explicit precedence statements, so precedence is recreated through the page hierarchy: one workspace, each project a page under "Projects", each project's root page the hub that wins on conflict.
