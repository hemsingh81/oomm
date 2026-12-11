# Review: Shell guard: remaining gaps

## Round 1: changes required
The independent `reviewer` subagent reviewed 17dc934 against `main` on 2026-12-11.
- **Full suite:** passes (e2e 567/0).
- **Timings:** within a few ms of main.
- **Hand probes:** run on fixtures built from `template/`, with main's guard swapped in for comparison.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| B1 | blocking | `e''val`, `e""val` and `ev\al` skip the eval check: the fast path (`guard-bash.sh:141`) tests the raw text | Fixed: fast path also tests the normalised text |
| B2 | blocking | A `git -C` value the guard can't read (`"$PWD"`, `$(git rev-parse …)`) is glued onto operands, so `git -C "$PWD" rm -r docs/work/F-1` is allowed at implement | Fixed: an unreadable `-C` value is judged as after a `cd` |
| B3 | blocking | `--git-dir`, `--work-tree` and `GIT_DIR=`/`GIT_WORK_TREE=` don't fill `ITEM_IDS`, so `git --work-tree=. rm -r docs/work/F-1` is allowed | Fixed: item ids loaded whenever the command mentions `git`/`GIT_` |
| B4 | blocking | The `git rm` pattern exemption is unsound: pathspec `*` crosses `/`, and `-r` removes folders (`git rm docs/work/F\*`, `git rm -r docs/work/F*`) | Fixed: `rm_pattern` matches the whole pattern (and folders with `-r`) |
| S1 | should-fix | Checkout/restore after a `cd` (or `--git-dir`/`--work-tree`) skip the folder check (`cd docs/work && git checkout -- F-1`) | Fixed: refused when a `work.md` differs from what it restores from (`restore_changes`) |
| S2 | should-fix | Arithmetic `((…))` words read as a function (new wrong block: `for ((i=0;i<3;i++))`) | Fixed: `((…))` skipped |
| S3 | should-fix | A function, alias or `source` is reported as "after a cd" | Fixed: the message names the word |
| S4 | should-fix | `install -m 644 x docs/work/F-1/work.md` is allowed (option values read as sources; also on `main`) | Fixed: option values skipped (`-m/-o/-g`, `-S`, long forms) |
| N1 | nit | `fold()` shadows the POSIX `fold` utility | Fixed: `name_fold` |
| N2 | nit | The Kelvin/long-s `sed` is inlined twice | Fixed: `kfold_stream` |
| N3 | nit | Patch reading takes hunk lines starting `--- `/`+++ ` as headers (over-blocks) | Fixed: hunk lengths from `@@` headers |

**Docs:** the known issue and the CHANGELOG are true only once B1–B4 are fixed. The e2e count in
`test-strategy.md` should come from QA.

Fixes in 59d14fa, tests first (30 new cases failed before): e2e 606/0, full suite passes on /bin/bash 3.2.

## Round 2: changes required
The `reviewer` subagent ran on 2026-12-11 against the round 1 fixes. It probed every round 1 finding again,
and each is now refused or allowed as it should be. Full suite: e2e 606/0. Timings are unchanged.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R2-B1 | blocking | An `eval` or a run-time command name inside `$((…))` or `((…))` is never read, because the arithmetic skip (`guard-bash.sh:241`, `:252`) hides the `$( )` and backticks inside it: `(( $(eval "…work.md") ))` is allowed at implement |  Fixed: arithmetic is its own context; `$( )` and backticks inside it are read |
| R2-S1 | should-fix | Checkout/restore after a `cd` is refused whenever any `work.md` differs from the source, even when committed (`cd src && git checkout HEAD~1 -- a.js`, `cd web && git checkout main -- package.json`) |  Fixed: only an operand that could name a folder holding work items; "differs from <source>" message |
| R2-S2 | should-fix | `lib.sh` line references in the living pages are off by 1–4 after the round 1 fixes |  Fixed: references regenerated from the function lines |

Fixes in 999a996, tests first (9 new cases failed before): e2e 617/0, full suite passes on /bin/bash 3.2.

## Round 3: changes required
The `reviewer` subagent reviewed a36bede on 2026-12-11. R2-B1, R2-S1 and R2-S2 are fixed, and probing the new arithmetic
context found no wrong blocks. Full suite: e2e 617/0.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R3-B1 | blocking | `$((` is always read as arithmetic, but bash and zsh run `$((…) )` as a command substitution around a subshell: `x=$((eval "…work.md") )` is allowed at implement (`guard-bash.sh:242`) |  Fixed: `arith_at` reads `$((` as arithmetic only when bash does |
| R3-B2 | blocking | `close_of` (`guard-bash.sh:193-202`) counts parentheses inside quotes, so a quoted `))` makes nested subshells look like arithmetic: `((eval "… #))") )` |  Fixed: `close_of` skips quoted and escaped text |
| R3-N1 | nit | `>` inside arithmetic is read as a redirect (`if (( x > 2 )); then …` is blocked when code is; also on `main`) |  Fixed: `<`/`>` masked inside plain arithmetic before the redirect parser |

Fixes in 67cfd7a, tests first (7 new cases failed before): e2e 633/0, full suite passes on /bin/bash 3.2. The fix pass also found a pre-existing hole (a redirect inside a double-quoted command substitution, also on `main`), recorded as a known issue.

## Round 4: approve
The `reviewer` subagent reviewed 0cce584 on 2026-12-11.
- R3-B1, R3-B2 and R3-N1 are fixed.
- Probes of `arith_at`, the quote-aware `close_of` and the arithmetic `<`/`>` masking found no new holes and no wrong blocks.
- `git log main..HEAD` holds only this item's commits, and `src/` doesn't exist.
- Full suite: e2e 633/0.
- Timings stay within the 20 ms budget.

**Not this change:** a pre-existing hole, also on `main`. `<<word` inside arithmetic is read as a heredoc, so the
lines after it are skipped. It is recorded as a known issue.

**After round 4:** CI's shellcheck (0.11.0, Ubuntu) found 4 warnings in `guard-bash.sh`: SC2209 at `:668` (`verb=mv`),
SC2324 at `:1058` (`key+=1`, a bit-string append on purpose), and SC1083 at `:1285` and `:1291` (`{` inside a bracket
pattern). Quoting fixes all four with the same meaning; bash 3.2 matches the quoted bracket pattern the same way.
`e2e: PASS=633 FAIL=0`.
The reviewer re-checked `git diff 0cce584..23d259e -- template/` and approves it: each change behaves exactly as before (old and new bracket patterns compared on 12 strings under bash 3.2 and zsh). CI confirms the lint.
