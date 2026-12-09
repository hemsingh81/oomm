---
id: 2026-12-09-related-speed-test-fails-now-and-then-with-could-n
title: related speed test fails now and then with could not parse HEAD
severity: low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8 (tests only)
work_item:                # docs/work/<id>/ once someone picks it up
sources: tests/related.sh
---

# Known issue: related speed test fails now and then with could not parse HEAD

## What happens
`tests/related.sh` sometimes fails its two speed checks ("results" 0 instead of 5, and the "+N more"
line missing), and prints `fatal: could not parse HEAD` dozens of times while it sets up 200 commits.
On 2026-12-09, run back to back on this Mac, main failed 2 of 6 runs and a branch 2 of 6. It never
failed when the machine was quiet; it fails more when other work is running.

## Who is affected, and how badly
Contributors and CI. `tests/run-all.sh` fails, and a rerun usually passes. The engine itself isn't
known to be affected (to confirm).

## How to reproduce
Run `bash tests/related.sh` a few times in a row, ideally while other tests run.

## Workaround
Rerun the suite.

## Cause (if known)
Unknown. Ask tech-lead. The error comes from git during the speed test's setup loop (`git add -A && git
commit` 200 times, `tests/related.sh:105-108`). That suggests a git process still running in the
background (for example one the engine starts) touching the fixture's HEAD at the same moment.
