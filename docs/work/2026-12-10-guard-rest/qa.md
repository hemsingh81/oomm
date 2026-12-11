# QA: Shell guard: remaining gaps

**Verdict: pass** (independent `qa` subagent, 2026-12-11, HEAD aea5ef5, /bin/bash 3.2.57, APFS). No defects.

## Acceptance criteria (requirement.md)
- **Method:** each row was fed to `guard-bash.sh` (or to `guard-edit.sh` for the edit rows) in fixtures built from
  this branch's `template/`, and again from `main`'s.
- **Items:** every row of items 5, 9–14 and 16–19 matched the expected result on the branch, as did G1 and G5. The
  stateful rows (11.13, 11.18, 13.3, 13.4) were run separately and passed.
- **Item 10:** rows 10.2–10.5 give 2. That is the "with Q3" result Hem accepted; the table's "0" is the pre-Q3 column.
- **`main`:** 83 of the 136 single-command rows give the old ("Now") result. Every "kept" row behaves the same on
  both builds.

## Refused in every phase
- **Refused as planned:** every `eval` spelling, `$EDITOR`, links made in the same command, unreadable patches
  (`git diff | git apply`, `-`), U+0001, and big brace lists.
- **Not refused** (correctly): `echo eval`, `git commit -m "…eval…"`, `$(date)`, `git apply --check`, `patch --dry-run`.

## Non-functional (mean of 10 hook calls, main build → branch)
- **Read-only:** `ls -la src` 56 → 55 ms, `git status` 51 → 51 ms.
- **Single-target writes:** +0 to +9 ms, except `git checkout main`, which was +21 ms on the first run and +8 to
  +13 ms on two repeats. All within the 20 ms target.
- **Worst cases:** 10,000 untracked files with `git clean -fd`, 5,000-file `git apply`, `patch` and `stash pop`, and
  ten 64-word brace lists all ran in 0.19–0.51 s, far under 5 s.

## Full suite
- `bash tests/run-all.sh`, plain and with `OOMM_TEST_BASH=/bin/bash`: "All suites passed".
- Counts: e2e 633, tools 120, ci 106, install 62, init 42, reports 45, related 38, tracker 89, demo 14, routing
  evals 165.
- **shellcheck:** not installed here. CI on Ubuntu passes on aea5ef5, shellcheck included.

## Exploratory
- 54 everyday commands (git, npm, make, pytest, pipes, loops, `cd docs && ls`, redirects to `/dev/null`) exit 0
  on both builds.
- Empty or invalid hook input is allowed.
- The test tier and implement phase behave as specified.

## Observations (not defects of this requirement)
1. A docs-only stash or patch of more than 1,000 paths counts as code (the documented cap), so it is a wrong block
   while code is blocked.
2. `nohup rm …` and `xargs rm < list` aren't parsed. This was already true on `main`.

## Not verified
Real zsh runs, Linux case folding, and coverage (none configured).
