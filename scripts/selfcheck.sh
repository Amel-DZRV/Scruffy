#!/usr/bin/env bash
# Layout and cross-reference assertions for the Scruffy repo. Exit 0 = all pass.
cd "$(dirname "$0")/.."
fails=0
check() {  # check "<description>" <command...>
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then :; else fails=$((fails+1)); echo "FAIL $fails: $desc"; fi
}
grep_empty() {  # pass when grep finds nothing
  ! grep -rniE "$1" "${@:2}" 2>/dev/null | grep -q .
}

# --- Task 0: feature lane copied and renamed
check "scruffy-feature exists"            test -f skills/feature/SKILL.md
check "ROLES.md replaces taimi_roles.md"  test -f skills/feature/ROLES.md
check "no taimi_roles.md"                 test ! -e skills/feature/taimi_roles.md
check "rename grep clean (DESIGN.md exempt)" bash -c '! grep -rniE "taimi|feature-dev|LEARNED\.md|pipeline/scripts|references/orchestration|Relentless" skills/feature/ --exclude=DESIGN.md | grep -q .'
check "feature SKILL name"                grep -q "^name: feature$" skills/feature/SKILL.md
check "feature SKILL not model-invocable" grep -q "^disable-model-invocation: true$" skills/feature/SKILL.md
check "feature SKILL has no argument-hint" bash -c '! grep -q "^argument-hint:" skills/feature/SKILL.md'
check "no .taimi run dir"                 grep_empty '\.taimi/' skills/feature/
check "pr-format path fixed"              bash -c '! grep -q "\`references/pr-format.md\`" skills/feature/SKILL.md'

# --- Task 1: bug lane moved, memory/ and shared/ exist
check "scruffy-bug exists"               test -f skills/bug/SKILL.md
check "old skills/take/ gone"                test ! -e skills/take/references/dossier.md
check "bug SKILL name"                   grep -q "^name: bug$" skills/bug/SKILL.md
check "bug SKILL not model-invocable"    grep -q "^disable-model-invocation: true$" skills/bug/SKILL.md
check "hook path updated"                grep -q '.scruffy/plugin/skills/bug/scripts/goal-check.sh' skills/take/SKILL.md
check "memory-seed/rules.md exists"      test -f memory-seed/rules.md
check "no LEARNED.md anywhere"           bash -c '! find . -name LEARNED.md -not -path "./.git/*" | grep -q .'
check "path template moved"              test -f memory-seed/TEMPLATE-path.md
check "paths README moved"               test -f memory-seed/README-paths.md
check "no skills/take/scripts refs"          grep_empty 'skills/take/scripts/' agents skills/bug verification
check "no skills/take/paths refs"            grep_empty 'skills/take/paths/' agents skills/bug verification
check "no skills/scruffy/ refs"          grep_empty 'skills/scruffy/' agents skills/bug verification
check "three scripts present once"       bash -c 'test -f skills/bug/scripts/pair-diff.py && test -f skills/bug/scripts/tree-diff.py && test -f skills/bug/scripts/ui-touch.sh && test ! -e skills/feature/mechanisms/pipeline/scripts'
check "shared/ exists"                   test -d shared

# --- Task 2: one proof block
check "proof-block.md exists"            test -f shared/proof-block.md
check "proof-block has tiers"            grep -q "^## Verdict tiers" shared/proof-block.md
check "bug engine cites it"              grep -q "shared/proof-block.md" skills/verification/SKILL.md
check "feature engine cites it"         grep -q "shared/proof-block.md" skills/feature/mechanisms/pipeline/references/verification.md
check "block not duplicated in bug engine" bash -c '[ "$(grep -c "^| Fails without fix" skills/verification/SKILL.md)" = 0 ]'

# --- Task 3: dispatcher
check "dispatcher SKILL exists"          test -f skills/take/SKILL.md
check "dispatcher name"                  grep -q "^name: take$" skills/take/SKILL.md
check "dispatcher is model-invocable"    bash -c '! grep -q "^disable-model-invocation: true$" skills/take/SKILL.md'
check "dispatcher routes to both lanes"  bash -c 'grep -q "skills/bug/SKILL.md" skills/take/SKILL.md && grep -q "skills/feature/SKILL.md" skills/take/SKILL.md'
check "owned flag defined"               grep -q "owned: no" skills/take/SKILL.md
check "intake.md exists"                 test -f skills/take/references/intake.md
check "interview.md exists"              test -f skills/take/references/interview.md
check "confidence rule present"          grep -qi "confidence" skills/take/references/interview.md
check "missing-button example present"   grep -qi "never built" skills/take/references/intake.md
check "bug lane has no intake gate"      bash -c '! grep -q "### Stop 1 — the intake gate" skills/bug/SKILL.md'
check "no Taimi in bug lane"             grep_empty 'taimi' scruffy-bug

# --- Task 4: orchestration shared, developer agent
check "orchestration.md in shared"       test -f shared/orchestration.md
check "orchestration gone from feature refs" test ! -e skills/feature/mechanisms/pipeline/references/orchestration.md
check "main thread is Team Lead"         grep -q "main thread" shared/orchestration.md
check "four plan fields"                 grep -q "what / files / criteria / depends on" shared/orchestration.md
check "fail memo per track"              grep -q "fail-memo-<track>-<n>.md" shared/orchestration.md
check "scope rule"                       grep -q "non-goals" shared/orchestration.md
check "developer agent exists"           test -f agents/developer.md
check "developer is sonnet"              grep -q "^model: sonnet$" agents/developer.md
check "team-lead tools no longer spawn"  grep_empty 'Spawning Developer agents' skills/feature/roles
check "RUNNER does not dispatch team lead" bash -c '! grep -q "Dispatch \`team-lead-<platform>\`" skills/feature/mechanisms/pipeline/RUNNER.md'
check "runner ladder: Agent first"       grep -qi "plain parallel \`Agent\`" shared/orchestration.md

# --- Task 5: reproduce first
check "apps.md exists"                   test -f skills/bug/references/apps.md
check "apps.md has DevApp row"           grep -q "DevApp" skills/bug/references/apps.md
check "step 3 gates step 4"              grep -q "No investigator runs until" skills/bug/SKILL.md
check "step 3 cites apps.md"             grep -q "references/apps.md" skills/bug/SKILL.md
check "non-UI artefact rule"             grep -q "cheapest falsifiable artefact" skills/bug/SKILL.md

# --- Task 6: Team Lead and fail memo in the bug lane
check "step 7 cites orchestration"       grep -q "shared/orchestration.md" skills/bug/SKILL.md
check "plan-only-when-earned removed"    bash -c '! grep -q "Plan only when it earns one" skills/bug/SKILL.md'
check "step 8 cites fail memo"           grep -q "fail-memo" skills/bug/SKILL.md
check "fix budget per track in bug lane" grep -q "per track" skills/bug/SKILL.md

# --- Task 7: shared PR mechanics
check "shared/pr.md exists"              test -f shared/pr.md
check "publish-evidence in shared/pr.md" grep -q "publish-evidence.sh" shared/pr.md
check "bug step 10 cites shared/pr.md"   grep -q "shared/pr.md" skills/bug/SKILL.md
check "feature RUNNER cites shared/pr.md" grep -q "shared/pr.md" skills/feature/mechanisms/pipeline/RUNNER.md
check "publish block not duplicated"     bash -c '[ "$(grep -l "PUSH REFUSED" skills/bug/SKILL.md shared/pr.md | wc -l | tr -d " ")" = 1 ]'

# --- Task 8: owned vs not-owned
for f in skills/feature/SKILL.md skills/feature/mechanisms/pipeline/RUNNER.md skills/feature/roles/docs-keeper/tools.md skills/feature/mechanisms/pipeline/references/pr-format.md skills/feature/mechanisms/council/RUNNER.md; do
  check "owned branch in $f" grep -q "owned: no" "$f"
done
check "draft when not owned"             grep -q "draft" skills/feature/mechanisms/pipeline/RUNNER.md
check "no unconditional init-project"    bash -c '! grep -q "Missing → \`scripts/init-project.sh" skills/feature/SKILL.md'

# --- Task 9: watch mode
check "watch.md exists"                  test -f skills/take/references/watch.md
check "watch red lines"                  grep -q "red test" skills/take/references/watch.md
check "watch never pushes"               grep -qi "never push" skills/take/references/watch.md
check "watch batches on expensive"       grep -qi "expensive loop" skills/take/references/watch.md
check "watch-tick.sh executable"         test -x skills/bug/scripts/watch-tick.sh
check "watch-tick usage"                 bash -c 'skills/bug/scripts/watch-tick.sh 2>&1 | grep -q "usage"'

# --- Task 10: learning layer
check "shared/learning.md exists"        test -f shared/learning.md
check "three memory-seed kinds"               bash -c 'grep -q "Recipe" shared/learning.md && grep -q "Path" shared/learning.md && grep -q "Rule" shared/learning.md'
check "precedence: skill wins"           grep -qi "skill wins" shared/learning.md
check "recipe template exists"           test -f memory-seed/TEMPLATE-recipe.md
check "recipe template frontmatter"      bash -c 'for k in name repo app derived_from last_run runs median_minutes; do grep -q "^$k:" memory-seed/TEMPLATE-recipe.md || exit 1; done'
check "ledger has recipe columns"        bash -c 'grep -q "recipe_hits" skills/bug/references/dossier.md && grep -q "minutes_saved" skills/bug/references/dossier.md'
check "bug lane cites shared learning"   grep -q "shared/learning.md" skills/bug/SKILL.md
check "retro step defined"               grep -qi "retro" shared/learning.md

# --- Task 11: install
check "install.sh executable"            test -x scripts/install.sh
check "install.sh parses"                bash -n scripts/install.sh
check "README has no copy install"       bash -c '! grep -qi "copying works too" README.md'
check "no stale repo-wide refs"          bash -c '! grep -rniE "feature-dev|bug-eater|screen-audit|LEARNED\.md" README.md skills/take skills/bug shared agents skills/verification memory-seed | grep -q .'
check "no intake gate leftovers"         bash -c '! grep -rniE "intake gate" README.md skills/take skills/bug skills/feature shared agents skills/verification memory-seed | grep -q .'
check "install removes old links"       bash -c 'grep -q "bug-eater" scripts/install.sh && grep -q "screen-audit" scripts/install.sh && grep -q "design-judge" scripts/install.sh'
check "install migrates memory"          grep -q ".scruffy/memory" scripts/install.sh
check "README names the plugin skills"   bash -c 'for s in take bug feature review design verification design-check design-rebuild; do grep -q "/scruffy:$s" README.md || exit 1; done'
check "plugin paths resolve"             python3 scripts/check-paths.py

# --- Final review fixes
check "goal hook on the dispatcher"      bash -c 'grep -q "^hooks:" skills/take/SKILL.md && grep -q "goal-check.sh" skills/take/SKILL.md'
check "no hook in bug lane frontmatter"  bash -c '! grep -q "^hooks:" skills/bug/SKILL.md'
check "goal-check honours tracks.pending" grep -q "tracks.pending" skills/bug/scripts/goal-check.sh
check "orchestration writes tracks.pending" grep -q "tracks.pending" shared/orchestration.md
check "bug lane writes tracks.pending"   grep -q "tracks.pending" skills/bug/SKILL.md
check "retro owned by dispatcher only"   bash -c '! grep -q "Run the retro" skills/bug/SKILL.md'
check "bug lane proposes rules"          bash -c '! grep -q "Write it down" skills/bug/SKILL.md'
check "backfill in dispatcher Setup 1"   grep -q "Ledger backfill" skills/take/SKILL.md
check "backfill gone from preflight"     bash -c '! grep -q "Ledger backfill" skills/bug/references/preflight.md'
check "candidate rules in interview"     grep -qi "candidate rule" skills/take/references/interview.md
check "dispatcher takes --project"       bash -c 'grep -q -- "--project <path>" skills/take/SKILL.md && grep "^argument-hint:" skills/take/SKILL.md | grep -q -- "--project"'
check "state.md carries repo_path"       grep -q "repo_path:" skills/take/SKILL.md
for f in skills/feature/SKILL.md skills/feature/mechanisms/pipeline/RUNNER.md skills/feature/mechanisms/council/RUNNER.md; do
  check "repo_path read in $f" grep -q "repo_path:" "$f"
done
check "no 'no --project flag'"           bash -c '! grep -q "no \`--project\` flag" skills/feature/SKILL.md'
check "Setup 5 resumes state.md"         grep -q "Never overwrite \`interview: closed\`" skills/take/SKILL.md
check "dispatcher loads fresh recipes"   grep -q "status: fresh" skills/take/SKILL.md
check "mixed batch order stated"         grep -qi "mixed batch" skills/take/SKILL.md
check "watch red line uses red-test.sha" grep -q "red-test.sha" skills/take/references/watch.md
check "watch no longer reads test_file"  bash -c '! grep -q "test_file" skills/take/references/watch.md'
check "watch resolves dossier by pr:"    grep -q "tickets/\*/state.md" skills/take/references/watch.md
check "pr.md records pr/branch/worktree" bash -c 'grep -q "\`pr:\`" shared/pr.md && grep -q "\`branch:\`" shared/pr.md && grep -q "\`worktree:\`" shared/pr.md'
check "bug step 10 records worktree"     grep -q "\`worktree:\`" skills/bug/SKILL.md
check "feature step 7 records worktree"  grep -q "\`worktree:\`" skills/feature/mechanisms/pipeline/RUNNER.md
check "watch-tick skips own login"       grep -q "api user" skills/bug/scripts/watch-tick.sh
check "watch.md says own comments skipped" grep -qi "authored by.*own\|own login" skills/take/references/watch.md
check "no harness worktree isolation"    bash -c '! grep -qiE "isolation: \"worktree\"|worktree isolation" shared/orchestration.md'
check "Team Lead adds track worktrees"   grep -q "git -C <repo_path> worktree add <path> -b <branch> <test-sha>" shared/orchestration.md
check "bug-lane track naming"            grep -q "<KEY>-track-<n>" shared/orchestration.md
check "interview record has its inputs"  bash -c 'grep -q "record_worktree:" skills/take/references/interview.md && grep -q "build-identity-before.txt" skills/take/references/interview.md && grep -q "bundle:" skills/take/references/interview.md && grep -q "bundle:" skills/bug/SKILL.md'
check "bug step 3 reuses the record install" grep -q "record_sha" skills/bug/SKILL.md
check "feature commands use installed paths" grep_empty '\.\./scruffy-bug/scripts/' skills/feature/mechanisms skills/feature/roles
check "bug lane takes no \$ARGUMENTS"   bash -c '! grep -q "ARGUMENTS" skills/bug/SKILL.md'
check "goal budget is per track"         bash -c '! grep -q "stop after 3 fix attempts" skills/bug/SKILL.md'
check "no feature-redirect row"          bash -c '! grep -q "not a bug — feature lane" skills/bug/SKILL.md'
check "plan.md always"                   bash -c '! grep -q "only when the change earned a plan" skills/bug/references/dossier.md'
check "path lookup is dispatcher Setup 6" grep -q "Setup 6" memory-seed/README-paths.md
check "capturer not dispatched at step 1" bash -c '! grep -q "at step 1" agents/evidence-capturer.md'
check "pr.md: symlink install only"      bash -c '! grep -q "install shape" shared/pr.md'
check "feature proof rows per criterion" bash -c '[ "$(grep -c "^| Fails without feature" shared/proof-block.md)" -ge 2 ]'

# --- Review lane
check "seats.json exists"              test -f skills/review/seats.json
check "resolver tests pass"            python3 -m unittest scripts/test_resolve_seats.py
check "no seat above high"             bash -c '! grep -qE "\"effort\": *\"(xhigh|max|ultra)" skills/review/seats.json'
check "reviewer prompt exists"         test -f skills/review/references/reviewer.md
check "contract has checked_and_sound" grep -q "checked_and_sound" skills/review/references/contract.md
check "judge has three verdicts"       bash -c 'for v in CONFIRMED REFUTED CONTESTED; do grep -q "$v" skills/review/references/judge.md || exit 1; done'
check "judge contests, not refutes, when unsure" grep -qi "can.t confirm.*CONTESTED" skills/review/references/judge.md
check "judge marks outside-diff"       grep -q "outside-diff" skills/review/references/judge.md
check "judge reads red-green result"   grep -qi "red-green test check" skills/review/references/judge.md
check "pr-reviewer is read-only"       bash -c 'grep -q "^tools: Read, Grep, Glob, Bash$" agents/pr-reviewer.md && grep -qi "never edit" agents/pr-reviewer.md'
check "no Mode 3 left"                 grep_empty 'mode 3|mode: review' skills/verification shared agents skills/take skills/bug skills/review README.md
check "verification names red-green"   grep -q "^# Red-green test check" skills/verification/SKILL.md
check "auditor has red-green mode"     grep -q "red-green" agents/proof-auditor.md
check "red-green accepts forced depth" grep -q "depth: deep" skills/verification/SKILL.md
check "review lane exists"             test -f skills/review/SKILL.md
check "review lane not model-invocable" grep -q "^disable-model-invocation: true$" skills/review/SKILL.md
check "lane calls the resolver"        grep -q "resolve-seats.py" skills/review/SKILL.md
check "lane handles needs-search"      grep -q "needs-search" skills/review/SKILL.md
check "lane fetches fork heads"        grep -q "pull/<n>/head" skills/review/SKILL.md
check "lane no harness isolation"      bash -c '! grep -q "isolation:" skills/review/SKILL.md'
check "lane integrity check"           grep -q "status --porcelain" skills/review/SKILL.md
check "lane red-green on codeless"     bash -c 'grep -qi "red-green test check" skills/review/SKILL.md && grep -q "codeless" skills/review/SKILL.md'
check "lane drafts only when settled"  grep -qi "settled" skills/review/SKILL.md
check "lane posts only on go"          grep -qi "only on his go\|only after his go" skills/review/SKILL.md
check "lane single-provider flag"      grep -q "single-provider run" skills/review/SKILL.md
check "lane outside-diff not inline"   grep -q "outside-diff" skills/review/SKILL.md
check "lane uses merge-base"           grep -q "merge-base" skills/review/SKILL.md
check "lane forces deep red-green"     grep -q "depth: deep" skills/review/SKILL.md
check "lane ignores red-green refs"    grep -q "refs/heads/scruffy-redgreen/" skills/review/SKILL.md
check "voice pairs file exists"        test -f memory-seed/voice/pairs.md
check "voice rules file exists"        test -f memory-seed/voice/rules.md
check "learning names voice"           grep -q "memory/voice" shared/learning.md
check "lane records posted pairs"      grep -q "voice/pairs.md" skills/review/SKILL.md
check "dispatcher routes review"       grep -q "skills/review/SKILL.md" skills/take/SKILL.md
check "argument-hint has review"       bash -c 'grep "^argument-hint:" skills/take/SKILL.md | grep -q "review <pr>"'
check "intake routes PR review"        bash -c 'grep "review PR #1234" skills/take/references/intake.md | grep -q "scruffy-review"'
check "review lane in run cap"         grep -q "Review lane" skills/bug/references/models.md
check "README names the review lane"   grep -q "/scruffy:review" README.md

# --- Design lane
check "design lane exists"               test -f skills/design/SKILL.md
check "design SKILL name"                grep -q "^name: design$" skills/design/SKILL.md
check "design lane not model-invocable"  grep -q "^disable-model-invocation: true$" skills/design/SKILL.md
check "design SKILL has no argument-hint" bash -c '! grep -q "^argument-hint:" skills/design/SKILL.md'
check "design lane takes no \$ARGUMENTS" bash -c '! grep -q "ARGUMENTS" skills/design/SKILL.md'
for f in preflight intake build capture visual-qa hand-off; do
  check "design reference $f.md exists" test -f "skills/design/references/$f.md"
done
check "seven-step progress block"        bash -c 'for s in "1 Preflight" "2 Intake" "3 Foundation" "4 Pilot screen" "5 Screens" "6 Integration" "7 Hand-off"; do grep -q "$s" skills/design/SKILL.md || exit 1; done'
check "design lane resumes from state.md" grep -q "continue from that step" skills/design/SKILL.md
check "two asks, one decision"           bash -c 'grep -q "Missing inputs" skills/design/SKILL.md && grep -q "Intake questions" skills/design/SKILL.md && grep -q "The review page" skills/design/SKILL.md'
check "design lane never merges"         grep -qi "does not merge" skills/design/references/hand-off.md
check "design PR always a draft"         grep -q "always a draft" skills/design/references/hand-off.md
check "design lane never MERGE-READY"    bash -c 'grep -q "never \`MERGE-READY\`" skills/design/references/hand-off.md && grep -q "Design lane tier criteria" shared/proof-block.md'
check "profile has its commands"         bash -c 'for k in install_cmd check_cmd test_cmd build_cmd launch_cmd open_state_cmd screenshot_cmd render_cmd shared_globs; do grep -q "^$k:" skills/design/references/preflight.md || exit 1; done'
check "profile proven before building"   grep -q "proven:" skills/design/references/preflight.md
check "intake closes once"               grep -q "intake: closed" skills/design/references/intake.md
check "shared files frozen"              bash -c 'grep -q "frozen" skills/design/references/build.md && grep -q "frozen" agents/developer.md'
check "visual rounds capped at three"    grep -q "After round 3" skills/design/references/build.md
check "developers never capture"         grep -qi "developers still never capture" skills/design/references/build.md
check "one device slot"                  grep -q "## The slot" skills/design/references/capture.md
check "no pixel diff against the design" grep -qi "never pixel-diffed" skills/design/references/visual-qa.md
check "three QA verdicts"                bash -c 'for v in "MATCH" "GAPS" "CANNOT JUDGE"; do grep -q "$v" skills/design/references/visual-qa.md || exit 1; done'
check "design-qa agent exists"           test -f agents/design-qa.md
check "design-qa is sonnet"              grep -q "^model: sonnet$" agents/design-qa.md
check "design-qa is read-only"           bash -c 'grep -q "^tools: Read, Grep, Glob, Bash$" agents/design-qa.md && grep -qi "never edit" agents/design-qa.md'
check "design lane no harness isolation" bash -c '! grep -rq "isolation:" skills/design/'
check "design commands use installed paths" grep_empty '\.\./scruffy-design/scripts/|\.\./scruffy-bug/scripts/' scruffy-design
check "review template has one data marker" bash -c '[ "$(grep -c "__RUN_DATA__" skills/design/assets/review.html)" = 1 ]'
check "review template has no placeholder art" grep_empty 'KINDS|Placeholder screens' skills/design/assets/review.html
check "build-review usage"               bash -c 'python3 skills/design/scripts/build-review.py 2>&1 | grep -q "usage"'
check "read-report usage"                bash -c 'python3 skills/design/scripts/read-report.py 2>&1 | grep -q "usage"'
check "fix round re-captures every state" grep -q "Re-capture \*\*every\*\* state" skills/design/references/hand-off.md
check "owner reason outranks QA"         grep -qi "outranks the QA verdict" skills/design/references/hand-off.md
check "dispatcher routes design"         grep -q "skills/design/SKILL.md" skills/take/SKILL.md
check "argument-hint has design"         bash -c 'grep "^argument-hint:" skills/take/SKILL.md | grep -q "design <handoff>"'
check "intake routes a design handoff"   bash -c 'grep "Claude Design handoff" skills/take/references/intake.md | grep -q "scruffy-design"'
check "design lane in run cap"           grep -q "Design lane, per run" skills/bug/references/models.md
check "ledger knows the design lane"     grep -q '`design`' skills/bug/references/dossier.md
check "orchestration names the design lane" grep -q "Design lane" shared/orchestration.md
check "README names the design lane"     grep -q "/scruffy:design\b" README.md

# --- Plugin
check "plugin.json names scruffy"        bash -c 'python3 -c "import json,sys; sys.exit(json.load(open(\".claude-plugin/plugin.json\"))[\"name\"]!=\"scruffy\")"'
check "marketplace lists scruffy"        bash -c 'python3 -c "import json,sys; m=json.load(open(\".claude-plugin/marketplace.json\")); sys.exit(not any(p[\"name\"]==\"scruffy\" and p[\"source\"]==\"./\" for p in m[\"plugins\"]))"'
check "hooks.json parses"                python3 -c "import json; json.load(open('hooks/hooks.json'))"
check "session hook parses"              bash -n hooks/session-start.sh
check "skill name matches its folder"    bash -c 'for d in skills/*/; do n=$(basename $d); grep -q "^name: $n$" $d/SKILL.md || exit 1; done'
check "no old lane folders at the root"  bash -c 'for d in scruffy scruffy-bug scruffy-feature scruffy-review scruffy-design verification memory; do test ! -e $d || exit 1; done'
check "no relative cross-skill paths"    grep_empty '\.\./(shared|memory|scruffy|scruffy-bug|scruffy-feature|scruffy-review|scruffy-design|verification|bug|feature|review|design|take)/' skills agents shared memory-seed
check "no ~/.claude/skills paths"        bash -c '! grep -rn "\.claude/skills/\|\.claude/agents/" skills agents shared memory-seed | grep -v "<repo>/\.claude/skills" | grep -v "derived_from" | grep -q .'
check "agents dispatched as scruffy:"    grep -q "scruffy:developer" shared/orchestration.md
check "seed holds no learned rules"      bash -c '! grep -q "^## 20" memory-seed/rules.md'

# --- design-check and design-rebuild
check "design-check exists"              test -f skills/design-check/SKILL.md
check "design-check is read-only"        grep -q "never edits, commits, checks out or pushes" skills/design-check/SKILL.md
check "design-check never arms the hook" grep -q "never writes \`evidence/audit.active\`" skills/design-check/SKILL.md
check "design-check sorts four ways"     bash -c 'for v in "not checked" rebuild "needs fixes" matches; do grep -q "\`$v\`" skills/design-check/SKILL.md || exit 1; done'
check "handoff format exists"            test -f skills/design-check/references/handoff.md
check "check scripts parse"              bash -c 'node --check skills/design-check/scripts/compare.mjs && node --check skills/design-check/scripts/mock-extract.mjs'
check "design-judge agent exists"        test -f agents/design-judge.md
check "design-rebuild exists"            test -f skills/design-rebuild/SKILL.md
check "design-rebuild has the goal hook" grep -q "audit-check.mjs" skills/design-rebuild/SKILL.md
check "goal hook self-test passes"       node skills/design-rebuild/scripts/audit-check.selftest.mjs
check "design-rebuild never merges"      grep -q "Never merges" skills/design-rebuild/SKILL.md

echo "selfcheck: $fails failure(s)"
exit $(( fails > 0 ))
