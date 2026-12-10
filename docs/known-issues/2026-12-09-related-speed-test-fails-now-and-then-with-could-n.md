---
id: 2026-12-09-related-speed-test-fails-now-and-then-with-could-n
title: related speed test fails now and then with could not parse HEAD
severity: low
status: fixed             # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8 (tests only)
work_item: docs/work/2026-12-10-related-flake/
sources: tests/related.sh
---

# Known issue: related speed test fails now and then with could not parse HEAD

## What happens
`tests/related.sh` sometimes fails its two speed checks ("results" 0 instead of 5, and the "+N more"
line missing), and prints `fatal: could not parse HEAD` dozens of times while it sets up 200 commits.
On 2026-12-09, run back to back on this Mac, main failed 2 of 6 runs and a branch 2 of 6. It never
failed when the machine was quiet; it fails more when other work is running.

## Who is affected, and how badly
Contributors and CI. `tests/run-all.sh` fails, and a rerun usually passes. The engine isn't affected (see Cause).

## How to reproduce
Run `bash tests/related.sh` a few times in a row, ideally while other tests run.

## Workaround
None needed since the fix (work item `docs/work/2026-12-10-related-flake/`).

## Cause
Git's own background auto maintenance, not the engine. After each commit, git 2.5x runs `git maintenance run
--auto --detach`. With the geometric strategy that starts a background `git repack -d` once 100 loose objects
build up. After about 190 of the speed test's commits, every commit started one. On a busy machine several
overlapped, with each other and with the next `git add` / `git commit`, and deleted packs still in use, so
HEAD's tree was lost. The fixtures ignore the tester's git config (`GIT_CONFIG_GLOBAL=/dev/null`), so nothing
turned it off.

## Fix
`tests/lib.sh:14-16` sets `maintenance.auto=false` for every suite through `GIT_CONFIG_*`. `tests/related.sh`
checks that `maintenance.auto` is `false` in the fixture.
