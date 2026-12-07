# Review: Related context for a work item

**Reviewer:** reviewer subagent · **Diff:** `main...feature/2026-12-07-related-context` (uncommitted) · **Date:** 2026-12-07

## Verdict
approve (no blocking findings); findings 1-3 fixed before QA as they make the command find nothing in
common cases.

## Findings
| # | Severity | File:line | Standard (§) | Problem | Failure scenario | Fix | Status |
|---|----------|-----------|--------------|---------|------------------|-----|--------|
| 1 | should-fix | template/.oomm/related.sh:15-22 | correctness | Only commits that also touch docs/work/<id>/ link files; merge commits list no files | docs and code committed separately, merged with --no-ff: `files` is [] | `git log --first-parent -m`: a merge counts as its whole branch; history used on the item's branch too | fixed; test "merge commit: code committed apart from the docs" |
| 2 | should-fix | template/.oomm/related.sh:31 | correctness | Item whose branch is the default branch ignores uncommitted changes | solo work on main: "No code files are known" | include `git diff HEAD` and untracked files whenever on the item's branch | fixed; test "item on the default branch" |
| 3 | should-fix | template/.oomm/related.sh:41-42 | correctness | `path:line` and folders in plans dropped | plan cites `src/x.js:12`: not found | strip `:line`; expand folders with `git ls-files` | fixed; test "plan paths" |
| 4 | should-fix | SETUP.md:451 | §9 docs | Engine row misses related.sh | stale living doc | added | fixed |
| 5 | nit | tests/related.sh:100 | tests | whole-second timing allows ~3 s | slow run passes | `time` with TIMEFORMAT=%R, `< 2.0` | fixed |
| 6 | nit | template/.oomm/related.sh:106 | ux | `--limit 0` prints empty heading | odd output | refuse 0 | fixed; test "limit 0 refused" |
| 7 | nit | SETUP.md related section | docs | intake missing from the list of skills | inconsistent with CHANGELOG | added | fixed |
| 8 | nit | template/.oomm/related.sh:84 | contract | `has` could include spec, not in the plan's contract | contract drift | `has` is retro / plan only | fixed |
| 9 | nit | template/.agents/skills/oomm-implement/SKILL.md:20 | style | 133-char line | readability | rewrapped | fixed |

## Re-review
Fixes checked by the author against the reviewer's reproductions: tests/related.sh 37/37 on bash 5 and
/bin/bash 3.2 (three runs each, stable). shellcheck not installed locally; CI runs it.
