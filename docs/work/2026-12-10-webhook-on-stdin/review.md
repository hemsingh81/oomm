# Review: Slack and Teams webhook address is passed on the curl command line

Base `main`. Two rounds.

## Round 1: approve
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | nit | `overview.md` line citations for `notify.sh` were 3 lines short | Updated (`:52-91`, `:1-148`), `last_reviewed` bumped |
| 2 | nit | `overview.md` said only tracker tokens go to curl on stdin | Webhooks added (`notify.sh:80-83`); clears the drift flag |
| 3 | nit | `test-strategy.md` count source and date | Cites this item's `qa.md`; date bumped |
| 4 | nit | No test for the `"` and `\` escaping the plan relies on | `tests/reports.sh`: the stand-in records the `-K -` config; a webhook with `"` and `\` must arrive escaped |
| 5 | nit | `url` overwritten with its escaped form | Separate local `esc` |

Evidence: real curl 8.7.1 reads `url = "…"` from `-K -`, including `"`, `\`, `?x=1&y=2`; a failed
connection still gives `000`. `printf` is a builtin and `sed` reads stdin, so the address is in no
process's arguments. The new argument check fails before the fix.

## Round 2: approve
All five round 1 nits fixed; `drift main` clean; reports 45/0. Two optional nits:
- `test-strategy.md` cites `qa.md` before it exists: written in QA.
- A newline in a webhook (or tracker token) would add a curl config line: logged as an improvement,
  `docs/improvements/2026-12-10-reject-newlines-in-secrets-written-to-curl-k-confi.md` (both scripts).
