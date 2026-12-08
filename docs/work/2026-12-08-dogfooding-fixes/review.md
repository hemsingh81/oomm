# Review: Dogfooding fixes

**Reviewer:** reviewer subagent (it has no write tool; its report is recorded here by the author)
· **Diff:** `main...fix/2026-12-08-dogfooding-fixes` (uncommitted) · **Date:** 2026-12-08

## Verdict
approve (no blocking findings); should-fix findings 1-4 fixed before QA.

## Findings
| # | Severity | File:line | Problem | Fix | Status |
|---|----------|-----------|---------|-----|--------|
| 1 | should-fix | template/.oomm/hooks/prompt-context.sh:99 | Filler stripped before every `starts()` check, so "please do the cleanup…" became a question (no hint on main) | `starts_q` strips filler for question openers only | fixed; evals "please do the cleanup…", "now have a look…" → none |
| 2 | should-fix | template/.oomm/oomm.sh:168 | `advance X --to` with no value looped forever (pre-existing) | every `shift 2` option dies with "'<opt>' needs a value" (oomm, init, tracker, tools, reports) | fixed; e2e "advance --to without a phase refused" |
| 3 | should-fix | SETUP.md:265 | routing kinds miss the agent report | added | fixed |
| 4 | should-fix | docs/improvements/{template-skills-shadowing,engine-flags-as-notes}.md | bodies still describe the proposals | *Outcome* sections added | fixed |
| 5 | nit | template/.oomm/oomm.sh usage | per-command help not mentioned | usage header says so | fixed |
| 6 | nit | plan.md:42 vs routing.tsv | plan said "so tell me why the build fails" → question; eval expects bug (existing failure-word rule) | recorded in *Context and decisions* (plan approved; not edited) | accepted |
| 7 | nit | prompt-context.sh:116 | `<task-notification` pattern not planned | dropped: the hook already ignores those prompts (line 18); eval → none | fixed |
| 8 | nit | prompt-context.sh:100 | `[:punct:]` separator ate "well-known" | separator `[[:space:],.!?;:]+` | fixed |
| 9 | nit | prompt-context.sh:118 | user words after a pasted report get only the agent hint | hint adds "words outside the report may be the user's own: ask" | fixed |
| 10 | nit | tests/e2e.sh:348 | heading test only checked the placeholder is gone | checks the title, and a title with `& # \` | fixed |
| 11 | nit | oomm.sh:247,1263,1309 | error said "note" for a phase; `bogus --help` exited 0; `route "--help"` printed help | wording "a value this command takes"; exit 1; `route` exempt | fixed |
| 12 | nit | work.md:3 | front-matter title lost `#` (`clean` by design) | left as is | accepted |

## Re-review
Author checked the fixes against the reviewer's reproductions: routing evals 165/165, e2e 213/213,
tools 119/119; the full suite passed before the last two small changes (hook pattern, eval row).
shellcheck not installed locally; CI runs it.
