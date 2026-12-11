# Review: Shell guard: remaining gaps

## Round 1: changes required
The independent `reviewer` subagent reviewed 17dc934 against `main` on 2026-12-11.
- **Full suite:** passes (e2e 567/0).
- **Timings:** within a few ms of main.
- **Hand probes:** run on fixtures built from `template/`, with main's guard swapped in for comparison.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| B1 | blocking | `e''val`, `e""val` and `ev\al` skip the eval check: the fast path (`guard-bash.sh:141`) tests the raw text | |
| B2 | blocking | A `git -C` value the guard can't read (`"$PWD"`, `$(git rev-parse …)`) is glued onto operands, so `git -C "$PWD" rm -r docs/work/F-1` is allowed at implement | |
| B3 | blocking | `--git-dir`, `--work-tree` and `GIT_DIR=`/`GIT_WORK_TREE=` don't fill `ITEM_IDS`, so `git --work-tree=. rm -r docs/work/F-1` is allowed | |
| B4 | blocking | The `git rm` pattern exemption is unsound: pathspec `*` crosses `/`, and `-r` removes folders (`git rm docs/work/F\*`, `git rm -r docs/work/F*`) | |
| S1 | should-fix | Checkout/restore after a `cd` (or `--git-dir`/`--work-tree`) skip the folder check (`cd docs/work && git checkout -- F-1`) | |
| S2 | should-fix | Arithmetic `((…))` words read as a function (new wrong block: `for ((i=0;i<3;i++))`) | |
| S3 | should-fix | A function, alias or `source` is reported as "after a cd" | |
| S4 | should-fix | `install -m 644 x docs/work/F-1/work.md` is allowed (option values read as sources; also on `main`) | |
| N1 | nit | `fold()` shadows the POSIX `fold` utility | |
| N2 | nit | The Kelvin/long-s `sed` is inlined twice | |
| N3 | nit | Patch reading takes hunk lines starting `--- `/`+++ ` as headers (over-blocks) | |

**Docs:** the known issue and the CHANGELOG are true only once B1–B4 are fixed. The e2e count in
`test-strategy.md` should come from QA.
