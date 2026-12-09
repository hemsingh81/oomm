---
id: 2026-12-09-test-and-ci-coverage-gaps
title: Test and CI coverage gaps
type: tech-debt
priority: medium
status: proposed          # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
work_item:
sources: tests/run-all.sh, .github/workflows/test.yml, .github/workflows/release.yml
---

# Improvement: Test and CI coverage gaps

## Problem or opportunity
Gaps found while writing `docs/quality/test-strategy.md`:
1. **bash 3.2 coverage may be partial.** `tests/run-all.sh` runs the suites with the first `bash` on the
   path. The engine also calls itself that way in places (for example `template/.oomm/oomm.sh:123`). So
   on the macOS job, only the calls that go through `OOMM_TEST_BASH` are sure to run on bash 3.2.
   (To confirm.)
2. **Windows** (Git Bash and WSL) is supported but has no CI job.
3. **CI examples untested.** The GitLab, Azure DevOps and Bitbucket examples in `template/.oomm/ci/examples/`
   have no tests.
4. **Root copy unchecked.** Nothing checks that this repository's `.oomm/` stays in step with
   `template/.oomm/` (apart from `config.json` and `generated.txt`). The upgrade does this today, by hand.
5. **shellcheck is optional on macOS.** It is skipped when not installed there, and the release run is
   Ubuntu only.

## Proposal
- Run the macOS job with `/bin/bash` first on the path.
- Add a `windows-latest` Git Bash job, even if it's allowed to fail at first.
- Add a test that parses each CI example.
- Add a test that diffs the root and template copies.
- Install shellcheck on the macOS runner.

## Value and cost
Catches portability and drift bugs before release. Each item is small: a workflow line or a short test.
Item 1 is the one most likely to hide real bugs.
