# Release: Shell guard: run-time targets, bash -c, find -delete, git stash, quoted substitutions, << in arithmetic, nohup/xargs

## Change summary
The shell guard reads what a command makes when it runs: redirects inside quoted `$( )`, `<<` in arithmetic, quotes or
comments, `find -delete`/`-exec`, `git stash`, `bash -c`/`sh -c`/`env -S` strings, trap actions, and wrappers such as
`nohup`, `xargs`, `nice`, `timeout` and `sudo`. A write to a path known only when the command runs is refused when it
could reach the records or code being protected; a variable's value counts as known only through an allow-list of safe
commands. Commands over 64 KiB, nested deeper than 32 levels, or that any parsing step fails on are refused (fail
closed). Wrong blocks removed: `mktemp`, `$TMPDIR` and `$HOME` targets on main, and patches over 1,000 paths. The full
list is in the CHANGELOG (v1.2.9).

## Definition of Done
- [x] Built as planned (plan approved 2026-12-11). Review approved in round 12 after eleven rounds of fixes (review.md).
- [x] QA passed (qa.md): 142 requirement rows, 0 mismatches; 33 everyday commands; full suite on bash 3.2, e2e 1142/0.
- [x] Awk output identical under BSD awk, mawk and busybox (review rounds 9–12).
- [ ] CI on the release commit: Ubuntu (bash 5, shellcheck) and macOS. Checked before merge. `pr-status` passes once the release is approved.
- [x] Docs: CHANGELOG, flow page, data model, test strategy; 6 known issues fixed, 2 opened (the class (b) limits), the 2026-12-09 umbrella issue updated, 1 improvement.

## Version and changelog
v1.2.9, a patch: fixes only. It also ships everything merged since v1.2.8 (webhook on stdin, the guard and `cd`, the
guard's earlier gaps, the related-test flake). `template/.oomm/VERSION` and `package.json` say 1.2.9; the CHANGELOG
section is `## v1.2.9 (2026-12-14)`. Hem asked on 2026-12-13 for the merge, push and npm release once the work is done.

## Rollout
1. Merge PR #34 to main and push.
2. Tag `v1.2.9` on main and push the tag. The `release` workflow checks the version, runs every suite, builds the
   archive with SHA256SUMS and an attestation, publishes the GitHub release and the npm package `oomm-ai-kit`.
3. Projects get it with `bash .oomm/oomm.sh upgrade`.

## Rollback
Revert the merge commit on main and release v1.2.10. A published npm version isn't removed; projects on 1.2.9 upgrade
to the fix.

## Approval
Recorded by `oomm.sh approve`, not here.
