# QA: related speed test fails now and then with could not parse HEAD

**Verdict: pass** (independent `qa` subagent, 2026-12-10, HEAD ddd5910, /bin/bash 3.2.57, git 2.54.0).

## Acceptance criteria (requirement.md, Expected)
| Criterion | Result | Evidence |
|---|---|---|
| Every suite passes the same way on a quiet or a busy machine | pass | Busy: 16 runs of `bash tests/related.sh`, 2 rounds of 8 in parallel. All 16 exited 0 with `related: PASS=38 FAIL=0`. Quiet: the full suite below. |
| No git errors while the fixtures are set up | pass | In the 16 logs, no `fatal`, `could not parse HEAD` or `bad tree` |

**The change:**
- `tests/lib.sh` exports `maintenance.auto=false` through `GIT_CONFIG_*`.
- `tests/related.sh` adds the guard check.
- `template/` is untouched.

## Full suite (`bash tests/run-all.sh`, exit 0)
```
shellcheck: SKIPPED: not installed
e2e: PASS=391 FAIL=0
tools: PASS=120 FAIL=0
ci: PASS=106 FAIL=0
install: PASS=62 FAIL=0
init: PASS=42 FAIL=0
reports: PASS=45 FAIL=0
related: PASS=38 FAIL=0
tracker: PASS=89 FAIL=0
demo: PASS=14 FAIL=0
routing evals: 165 passed, 0 failed
routing evals: 165 passed, 0 failed (initiative tier off, feature tier trimmed)
All suites passed.
```

## Not verified
- **shellcheck:** not installed here; it runs on the pull request in CI on Ubuntu.
- **The forced repro:** QA didn't re-run it. The investigator ran it before and after: 4/6 runs with git errors
  before, 0/6 after.
- **Proof limits:** a flake can't be proven gone by passes alone. The cause is proven, and the fix removes it.

## Defects
None.
