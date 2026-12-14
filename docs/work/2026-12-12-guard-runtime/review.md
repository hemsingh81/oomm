# Review: Shell guard run-time targets

## Round 1: changes required
The `reviewer` subagent reviewed 6155dcf on 2026-12-12. Full suite passes (e2e 815/0); shellcheck is not
installed locally, so CI checks it. Probes ran in a scratch fixture, branch hook vs `main`'s.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| B1 | blocking | `find … -exec rm -rf {} +` without `-type d` never lists folders (`guard-bash.sh:920` pattern needs a second `" -"`), so `find docs/work -name F-1 -exec rm -rf {} +` removes an item folder in every phase |  Fixed: `-exec` words looped; `rm -r/-R/-d/-fr/--recursive/--dir` and `rmdir` list folders |
| S1 | should-fix | `find` tests after an action are taken as filters (`find docs/work/F-1 -delete -name '*.txt'` deletes everything) |  Fixed: tests collected only before the first action |
| S2 | should-fix | `find` starts `~…`, `$HOME/…`, `~+` and unknown starts are judged one level deep, not recursively |  Fixed: `~`, `~/`, `$HOME`, `~+` resolved; unknown starts judged by last part (depth irrelevant to the rules) |
| S3 | should-fix | `-c` string skipped for `"bash" -c`, `b\ash -c`, `bash -c --`, `--rcfile`/`--init-file`, `/usr/bin/env bash -c` |  Fixed |
| S4 | should-fix | wrappers given by path or with a backslash (`/usr/bin/env`, `/usr/bin/nohup`, `\nohup`, `/usr/bin/xargs`) aren't skipped |  Fixed: names matched without quotes, backslashes and path |
| S5 | should-fix | long wrapper options with a separate value (`sudo --user root`, `timeout --signal KILL 5`, `xargs --max-procs 4`) aren't skipped |  Fixed: value-taking long options; `time --output` a target |
| S6 | should-fix | GNU `time -o <file>` is never a target (fast-path regex at `:530` needs two spaces; `/usr/bin/time` not matched), though docs say it is |  Fixed: fast-path regex; `/usr/bin/time`, `--output=` |
| S7 | should-fix | `IFS= read -r f` (prefix assignment) doesn't make `f` unknown, so its earlier plain value is used |  Fixed: `read`/`getopts`/`mapfile`/`printf -v` after prefix assignments |
| S8 | should-fix | regression: `"$TMP"DIR` is unquoted to `$TMPDIR` and resolved outside the repository (`flush_dq :376`) |  Fixed: unquoted references written as `${name}` |
| S9 | should-fix | over 1,000 paths, a path that is itself a symlink isn't checked (`cap_rest :828-830`) |  Fixed: symlink paths judged on their own over the cap |
| S10 | should-fix | `echo "$(date)" > docs/n.md` is +22 to +25 ms over `main`, past the 20 ms target |  Fixed: +14 ms (cheaper `resolve_known`) |
| N1 | nit | an assignment after the use is still substituted (`echo x >> "$f"; f=docs/n.md`) |  Fixed: only uses after the assignment are substituted |
| N2 | nit | `oomm.sh drift` flags the closed known issue `2026-12-09-shell-guard-resolves-relative-paths-…` (historical line reference); say so at release |  Noted for release |
| N3 | nit | other wrappers (`chronic`, `ionice`, `flock`, `caffeinate`, `watch`, `parallel`) aren't listed as a residual |  Fixed: listed in the umbrella known issue |

Fixes in 8fd8fa1 (tests: 45 new cases failed first), 222ecda (guard), 76f188d (docs): e2e 867/0, full suite passes on /bin/bash 3.2.

## Round 2: changes required
The `reviewer` subagent reviewed 76f188d on 2026-12-12. Every round 1 finding re-probes as fixed; full suite passes
(e2e 867/0); `echo "$(date)" > docs/n.md` is +13 ms.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R2-B1 | blocking | `find … -exec mv {} …` (and `git mv`) of a matched folder moves an item folder or `docs/work` in every phase (`find_targets` action loop `:946-950`; only `rm -r`/`rmdir` list folders) |  Fixed: `mv`, `git mv`, `ln`, `rmdir`, `cp -r/-R/-a` list matched folders (`rsync` dropped in round 3, R3-S3) |
| R2-S1 | should-fix | regression from S5: `xargs --eof` and `--max-lines` take an optional value only with `=`, so `ls \| xargs --eof rm -rf` is allowed (WRAP_AWK `:80`, one_part `:1411`) |  Fixed |
| R2-S2 | should-fix | `env -S'…'`, `-S"…"`, `--split-string=…` and `--split-string …` aren't read (`PREP_AWK :213`) |  Fixed |
| R2-S3 | should-fix | GNU `time -f FORMAT` / `--format FORMAT` hides the command (also on `main`) |  Fixed |
| R2-S4 | should-fix | conditional, subshell and prefix-only assignments taken as definite (`[ -n "$OUT" ] \|\| OUT=docs/r.md`, `(f=…)`, `f=… true`, `! read`) (variable awk `:1265-1273`) |  Fixed: new VAR_AWK counts only definite assignments |
| R2-S5 | should-fix | unresolved `~`, `~+`, `~-`, `$HOME` targets go to `__ANY__` without the last-part check (`emit :724-725`), so `HOME=$HOME; find ~/…/docs/work -name work.md -delete` and `rm ~+/docs/work/F-1/work.md` pass (also on `main`) |  Fixed: unresolved `~`/`$HOME` forms go through the last-part judgement |
| R2-S6 | should-fix | `$HO\ME/…` and `$HO''ME/…` are read as `$HOME` (strip at `:710` before the match) (also on `main`) |  Fixed: HOME matched before stripping |
| R2-S7 | should-fix | wrong block: `for f in docs/n.md docs/sub/n.md; …` judged as a literal brace list (`expand_braces :2010`), though the CHANGELOG lists it as fixed |  Fixed: one target per loop word, capped at 64 |
| R2-N1 | nit | array elements, namerefs and `${f:=…}` aren't tracked; list as residuals |  Listed as residuals |
| R2-N2 | nit | N1 ordering doesn't apply to lifted or spliced text (`echo "$(echo x >> $f)"; f=…`) |  Fixed: lifted and spliced text judged at its position |
| R2-N3 | nit | drift still lists the closed `2026-12-09-…relative-paths…` issue (as N2) |  Noted for release |

**CI on 1f2d725 (Ubuntu):** 23 `find` tests failed because FIND_AWK used an awk variable named `and`, a gawk builtin (fatal in gawk); renamed. shellcheck 0.11 found 9 warnings (SC2125, SC2088, SC2178, SC2128); fixed. Awk programs checked for gawk reserved names and mawk-safe bracket classes; only BSD awk is installed locally, so CI confirms Linux.

Fixes in cd031d5 (tests: 27 new cases failed first), 7568440 (guard), a0cc111 (docs): e2e 900/0, full suite passes on /bin/bash 3.2. One timing regression: a nested `for` loop of 72 files takes 755 ms (was 297), still far under 5 s.

## Round 3: changes required
The `reviewer` subagent reviewed a0cc111 on 2026-12-12. Every round 2 finding re-probes as fixed, under BSD awk and
mawk. All ten awk programs compile and give identical output under BSD awk, mawk 1.3.4 and busybox awk; none
uses a gawk reserved name. Full suite: e2e 900/0.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R3-B1 | blocking | per-word `for` loop copies are capped per simple command, not per command (VAR_AWK `copies :1320-1328`): a 2,360-character loop with 90 segments takes 35 s, past the hook's 30 s timeout, so a `work.md` write after it goes through |  Fixed: one budget of 64 copies per command, then the brace list; 90 segments now 3.5 s |
| R3-S1 | should-fix | the command-word pass skips `__SH<n>__`/`__SPL<n>__` (`:619`), so a user-typed `__SH1__` (or an alias of that name) escapes the "unknown command is a cd" rule |  Fixed: a command typing any guard marker name is refused in every phase (also closed `${__CS1__}` posing as a temp path) |
| R3-S2 | should-fix | `env` with bundled flags before `-S` (`env -iS '…'`, `env -vS'…'`) isn't read (`PREP_AWK :216-217`) |  Fixed |
| R3-S3 | should-fix | `find … -exec rsync … {}` sets `rmd` but `one_part` has no `rsync` case, so nothing is judged; the CHANGELOG and R2-B1 outcome claim it |  rsync dropped and listed as a residual |
| R3-N1 | nit | function bodies are taken as definite assignments, and `time f=…` isn't counted |  Fixed |
| R3-N2 | nit | loop copies keep the segment's leading keyword (`do echo …; do echo …`) |  Fixed |
| R3-N3 | nit | drift lists the closed `2026-12-09-…relative-paths…` issue (noted for release) |  Noted for release |

CI on 0361878 (round 2 code) passed on Ubuntu (gawk, shellcheck 0.11) and macOS. Fixes in c503556 (tests failed first on a0cc111), e19afb6 (guard), 447d021 (docs): e2e 908/0, full suite passes on /bin/bash 3.2.

## Round 4: changes required
The `reviewer` subagent reviewed 447d021 on 2026-12-12. Round 3 findings re-probe as fixed: the loop budget
holds (every multiplication tried, up to 64×64 nested loops and loops inside `-c` strings and `$( )`, runs in
under 3 s). Awk programs give identical output under BSD awk, mawk and busybox awk. Full suite: e2e 908/0.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R4-B1 | blocking | `emit` passes any target starting with `__` through as a marker (`:722`, also `:790`, `:2239-2292`), skipping the run-time, after-cd and `~` rules: `echo x >> "__$OUT"` and `cd docs/work/F-1 && echo x >> __z/../work.md` write the record at implement (the line predates this item) |  Fixed: every emitted marker starts with a `\002` byte; a raw `\002` in a command is refused; matches use the byte, never a typed `__*` |
| R4-B2 | blocking | VAR_AWK `subst` (`:1325`) writes a kept name back unbraced, so a following value glues onto it: `$HO$g` with `g=ME/…` becomes `$HOME/…` and is resolved outside the repository |  Fixed: kept names written braced |
| R4-S1 | should-fix | the marker-name refusal (`:40-45`) runs over the raw command in every phase, so `grep -n '__ANY__' …`, `git log -S__TILDE__`, a commit message or a docs heredoc naming a marker is refused |  Fixed: the marker-name refusal is removed (made unnecessary by the `\002` markers) |
| R4-S2 | should-fix | bundled wrapper options ending in a value letter (`env -iu X`, `sudo -nu root`, `timeout -vs KILL`, `env -iC /tmp`) hide the command |  Fixed: value letters per wrapper, read inside bundles |
| R4-N1 | nit | the command-word skip tests the normalised word, so `__S\H1__` is skipped but not refused (`:625`) |  Fixed by the `\002` markers |
| R4-N2 | nit | the e2e "under 5 s" timing test could flake on a loaded CI runner |  Fixed: bound 20 s, time printed; loop past the budget is a run-time name (90 segments now 1.3 s) |

CI on acc31a6 (round 3 code): Ubuntu passed with shellcheck; macOS failed only the 5 s timing test (R4-N2). Fixes in a49ada4 (tests: 21 of 25 new cases wrong on 447d021), 6c49619 (guard), e84a85d (docs): e2e 931/0, full suite passes on /bin/bash 3.2.

## Round 5: changes required
The `reviewer` subagent reviewed e84a85d on 2026-12-12. R4-B1, R4-B2 and R4-S2 re-probe as fixed; R4-S1's everyday
reads are allowed again. Every marker use goes through the `\002` byte; awk output is identical under BSD awk, mawk
and busybox awk. Full suite: e2e 931/0 (the timing test printed 2 s).

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R5-B1 | blocking | a patch file read from disk can name a path starting with a raw `\002` byte (PATCH_AWK `unq :1137`, `cap_paths :1184`), which `emit` (`:729`) passes through as a marker; with a symlink of that name to an item folder, `patch -p1 < x.patch` writes the record at implement |  Fixed: `\001`/`\002` read as `?` in every path read from a file or git output (`cap_paths`, find's stream) |
| R5-S1 | should-fix | past the 64-copy budget a loop variable is a run-time name (`copies :1347`), so `for f in n1 … n100; do echo x > docs/$f.md; done` is refused in every phase (round 4 allowed it) |  Fixed: brace list past the budget again; a loop variable is scoped to its own body |
| R5-S2 | should-fix | `vl()` lacks sudo's `-R` / `--chroot`, so `sudo -R / rm -rf docs/work/F-1` hides the command (`:82`, `:1557`, `:95`, `:1541`) |  Fixed |
| R5-N1 | nit | the raw `\002` refusal message suggests `printf '\001'` (`:40-41`) |  Fixed |

CI on 3429e5f (round 4 code) passed on Ubuntu and macOS. Fixes in 550c5c7 (tests failed first on e84a85d), d61f876 (guard), df9bbb3 (docs): e2e 939/0, full suite passes on /bin/bash 3.2. The 90-segment worst case is back to 3.5 s (brace list).

## Round 6: changes required
The `reviewer` subagent reviewed df9bbb3 on 2026-12-12. R5-B1 (the whole class of paths read from files or git
output), R5-S1 and R5-S2 re-probe as fixed. Timing targets are met (mean of 30–40 interleaved calls): read-only
commands within −5 to 0 ms; writes within +19 ms, the `$(…)` forms having the least headroom. Full suite: e2e 939/0.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R6-B1 | blocking | per-body loop scoping (`valof :1338-1347`, `reasg :1330-1334`) misses a nested `for`/`select` of the same name and assignments in a `-c` string or lifted `$( )` inside the body, so `for f in a b; do for f in docs/work/F-1/work.md; do :; done; echo x >> $f; done` writes the record at implement |  Fixed: a loop's value applies only if nothing in the body, in any region, may set the name (nested loops included) |
| R6-B2 | blocking | "set once, so known" misses setters behind `command`/`builtin`/`\`, namerefs (`declare -n`), and `.`/`source`/unknown commands, so `f=docs/n.md; command read f < /tmp/l; echo x >> $f` writes the record at implement (predates round 5) |  Fixed: setters read through `builtin`/`command`/`\`; `declare -n` resolves nothing; `.`, `source`, `eval` and possible functions set every variable after them |
| R6-N1 | nit | the redirect scan forks `printf \| grep \| sed` for every part, marker lines included (`:1645`); guarding it with a `>` test saves about 7 ms on `$(…)` writes |  Fixed: `$(date)` write now +5 ms |

CI on 3b7198c (round 5 code) passed on Ubuntu and macOS. Fixes in 1f78192 (tests: 24 new refusals were 0 on df9bbb3), 3376570 (guard), 210d4b1 (docs): e2e 966/0, full suite passes on /bin/bash 3.2. Rule from here on: whenever the guard can't be sure of a variable's value, it is a run-time name. New cost: a variable used after a function, alias, sourced file or uninstalled program is a run-time name (e.g. `tmp=$(mktemp); mytool; echo x > "$tmp"` is refused when `mytool` isn't installed).

## Round 7: changes required
The `reviewer` subagent reviewed 210d4b1 on 2026-12-12. Every R6-B1 and R6-B2 form re-probes as fixed; awk output is
identical under BSD awk, mawk and busybox; `echo "$(date)" > docs/n.md` is +4 to +12 ms. Full suite: e2e 966/0.
Arithmetic and `let`, `case` arms, zsh `nocorrect`/`time`/`!`, `zparseopts`, `vared`, `export -n`, `cd` and `[[ ]]`
were checked and are not findings.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R7-B1 | blocking | "known" still means "no setter on a deny-list was seen"; nine more setters the guard doesn't notice let a `work.md` write through at implement: `trap '…' DEBUG`/`ERR`, `unset f; : ${f:=…}`, `f[0]=…`, `printf -vf`, zsh `print -v`, zsh `noglob`, a function redefining a known name (`ls() { read "$1"; }`), aliases on later lines, and IFS splitting of a known unquoted value (`seg :1288-1303`, `asg :1251-1253`, `:1428-1429`). The reviewer recommends inverting to an allow-list | Hem chose the allow-list. Fixed: `safe()` allow-list in VAR_AWK; the deny-list removed |
| R7-N1 | nit | cost of the round 6 rule: after a shell function or uninstalled name, a variable target outside the repository is refused while code is blocked (`log=/tmp/build.log; nvm use; npm test > $log 2>&1`), which `main` allowed | Hem chose to name the tool managers on the allow-list. Fixed |

Fixes in 3fd1af4 (tests: 18 of 45 new cases wrong on 210d4b1), b93f672 (guard), 2152005 (docs): e2e 1011/0, full suite passes on /bin/bash 3.2. Loop worst case 90 segments: 829 ms. New refusals, as specified: a variable target after `trap … EXIT`, `unset`, `shopt`, `declare`/`local`, `getopts` or a `while read` loop.

**CI flake to fix with the next batch:** on c5b715e (round 6 code) macOS failed only `a 500-file patch judged in under 5 s`; the same code passed on e23ac0a and 5653715. The e2e timing tests with a 5 s bound flake on the macOS runner, like R4-N2.

## Round 8: changes required
The `reviewer` subagent reviewed 2152005 on 2026-12-12. Every R7-B1 form and the R7-N1 cases re-probe as fixed; awk
output is identical under BSD awk, mawk and busybox; `echo "$(date)" > docs/n.md` is +7 ms. Full suite: e2e 1011/0.
Audit of the allow-list: the child-process tools, wrappers, `printf` without `-v`, `shift`, `[[`/`((`, and
`export`/`readonly` with plain assignments are sound.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R8-B1 | blocking | the allow-list still trusts five ways to set a variable: zsh `set -A f …`; zsh `${f::=…}` and `${(A)f=…}` (`:1309`); escaped `export f''=…` / `export f\=…` (`:1301`); `cd`/`pushd`/`popd` setting `PWD`/`OLDPWD`; zsh `repeat N do … done` not tracked as a loop (`:1274`) | |
| R8-S1 | should-fix | `conda activate` and mise source activation scripts and config the agent can write (`activate.d/*.sh`, `.mise.toml [env]`), so they can set any variable; nvm, pyenv, rbenv, sdk and asdf don't | Hem: take conda and mise off; Fixed: conda and mise off; profile-function residual documented |
| R8-S2 | should-fix | wrong blocks in every phase: `tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT; curl -s x > "$tmp"` and a `while read -r l` loop before a variable target; also `unset X`, `shopt -s nullglob`, `local x=1` | Hem: adopt both refinements; Fixed: EXIT-only traps, literal-name read/unset/getopts/local, shopt without expand_aliases |
| R8-S3 | should-fix | trap strings are never read: `trap 'rm -rf docs/work/F-1' EXIT` is allowed at implement (also on `main`) | Hem: fix here; Fixed: trap actions spliced like `-c` strings |

Fixes in 6de9aec (tests: 37 new cases wrong on 2152005; timing bounds 5 s → 15 s, times printed), 059cd5a (guard), 63d41ed (docs): e2e 1060/0, full suite passes on /bin/bash 3.2. direnv kept on the allow-list (it only runs as a child; `eval "$(direnv …)"` is already unsafe).

## Round 9: changes required
The `reviewer` subagent reviewed fb795ff on 2026-12-13. Every R8 form re-probes as fixed; the literal-name setters,
trap splicing, leading-redirect skip, `repeat` and NOK hold; keeping `direnv` on the allow-list is sound (it only runs
as a child). Awk output identical under BSD awk, mawk and busybox; `echo "$(date)" > docs/n.md` is +7 to +9 ms.
Full suite: e2e 1060/0.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R9-B1 | blocking | zsh runs an EXIT trap set inside a function when the function returns; DIS misses anonymous functions `() { … }` (`:1501`), so `f=docs/n.md; () { trap 'printf -v f %s …/work.md' EXIT; }; echo x >> $f` writes the record at implement |  Fixed: DIS matches `()` with only blanks between |
| R9-B2 | blocking | zsh `read -A` with no name sets `reply`, not `REPLY` (`:1356`) |  Fixed |
| R9-S1 | should-fix | wrong blocks in every phase: (a) `while IFS= read -r l` and `IFS=, read …` (a prefix `IFS=` is temporary); (b) `trap '…' EXIT INT TERM`; (c) NOK matches `${kv%%=*}` and `${PORT:=3000}` makes every variable unknown; (d) `trap "rm -rf $tmp" EXIT` |  Fixed (a)-(c); (d) kept refused: a double-quoted trap string is expanded then re-read as code, like `eval`; the CHANGELOG says to use single quotes |

Fixes in 535239e (tests: 13 new cases wrong on fb795ff), c7c6508 (guard), e0d3f80 (docs): e2e 1085/0, full suite passes on /bin/bash 3.2.

## Round 10: changes required
The `reviewer` subagent reviewed a38475d on 2026-12-13. R9-B1, R9-B2 and R9-S1 (a)–(c) re-probe as fixed; the R9-S1 (d)
reasoning (double-quoted trap strings are re-read as code) is sound; DIS `()` causes no wrong blocks; awk output identical
on 120 real inputs under BSD awk, mawk and busybox. Full suite: e2e 1085/0.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R10-B1 | blocking | temporary `IFS=` list (`:1335`) misses `builtin`, `local` and other declaration builtins, which keep IFS under zsh `POSIX_BUILTINS` |  Fixed |
| R10-B2 | blocking | trap action variables are resolved as of the end of the region (`:1518`, `:1529-1533`), but the action can fire earlier (`exit`, `set -e`, a signal): `trap 'echo x > "${g}src/lib/y.js"' EXIT; exit 0; g=docs/` |  Fixed: a trap-action variable counts only when set once before the `trap`, in the same region, and unchanged after (keeps the mktemp trap idioms Hem kept in rounds 8–9) |
| R10-B3 | blocking | KILL/NOK regex (`:1522-1525`) misses zsh `${~f::=…}`, `${=f::=…}`, `${^f::=…}` and `${(P)${:-f}::=…}` (regression from round 9's broad NOK) |  Fixed: DEF_AWK; exact `${name=`/`:=`/`::=` marks the name, any other `${…=…}` makes all unknown |
| R10-B4 | blocking | a trap inside another trap's action isn't seen when the outer action is judged (`:1529-1533`) |  Fixed: any `trap` inside a region marks it dirty |
| R10-B5 | blocking | the whole command is passed to awk through the environment (`:1587`); past the OS limit (128 KiB per string on Linux) awk fails to start and the hook allows the command |  Fixed: commands over 64 KiB refused; every parse step fails closed; no command in the environment |
| R10-B6 | blocking | `set` is safe unless `-A` (`:1342`), but `set -k` in POSIX mode assigns `name=value` arguments of special builtins (older, since round 7) |  Fixed: `set` safe only for -e/-u/-x/pipefail-style options |
| R10-S1 | should-fix | `kill`/`wait` aren't on the allow-list, so `trap 'kill $pid 2>/dev/null' EXIT INT TERM` is refused in every phase |  Fixed (`wait -p` unsafe) |
| R10-N1 | nit | the trap refusal message should say "in single quotes" |  Fixed |

CI on a38475d (round 9 code) passed on Ubuntu and macOS. Fixes in ebfcff5 (tests failed first on a38475d), 7c72156 (guard), 86ab2e0 (docs): e2e 1113/0, full suite passes on /bin/bash 3.2. New refusals: `set -o vi`, `set -a`, `${f:+x=y}`, `IFS=: local …`, commands over 64 KiB.

## Round 11 (last round): changes required
The `reviewer` subagent reviewed 8207ca4 on 2026-12-13. R10-B1 to R10-B6, R10-S1 and R10-N1 re-probe as fixed (one R10-B1
form, `zsh --emulate sh -c`, is also open on main: K1). The R10-B2 rule (a trap-action variable counts only if set once,
before the `trap`, in the same region, and unchanged after) is safe. DEF_AWK and VAR_AWK are identical under BSD awk,
mawk and busybox. Full suite passes; e2e 1113/0. Judgment: far safer than main for this item's problems; approvable once
B1–B3 are fixed. Under Hem's 2026-12-13 decision, class (a) findings are fixed now and class (b) go to the register.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R11-B1 | blocking (a) | deep `$(`/`${` nesting makes PREP/MASK/DEF run past the 30 s timeout (4.5 KB input: 56 s; main 1.6 s), so a write in the same command runs |  Fixed: an O(n) pass before PREP refuses nesting past 32 levels (`$(`, `${`, `(`, `{`, backtick); both inputs refused in 0 s |
| R11-B2 | blocking (a) | arithmetic assignments (`(( f = 5 ))`, `f++`, `$(( f = 5 ))`, `[[ 1 -eq f=5 ]]`) aren't setters; with `..` the number reaches code |  Fixed: assigning arithmetic in `((…))`, `$((…))`, `$[…]` or `[[ -eq … ]]` operands makes every variable unknown |
| R11-B3 | blocking (a) | parent variables are resolved inside single-quoted `bash -c`/`sh -c`/`zsh -c` strings and `env -S` (`:1497-1503`), but a child sees only exported ones: `g=docs/; bash -c 'echo x > "${g}src/lib/y.js"'` |  Fixed: in a single-quoted/`\$`/heredoc `-c` or `env -S` splice, only variables set inside it count |
| R11-S1 | should-fix (a) | `set -E`, `-f`, `-v`, `-C` (and `-o errtrace/noglob/verbose/noclobber`) are refused, e.g. `set -Eeuo pipefail` |  Fixed |
| R11-S2 | should-fix (a) | record Hem's confirmation of the R10-B2 rule, which departs from "trap-action variables never known" | Done: Hem chose "Keep it" (work.md, 2026-12-13) |
| R11-S3 | should-fix | some parse stages (S1 `:610`, cd `:1240`, target split `:1696`, find `:1033`, patch `:1193`) have no exit-code check, but the docs say every failure is refused |  Fixed: every parse stage now fails closed |
| K1 | class (b) | `zsh --emulate sh -c '…'`: the `-c` string isn't read (also on main) |  Fixed: `--emulate` takes a value |

Fixes in ae2f32e (24 tests; the refusal ones gave 0 on 8207ca4), fa1f0e3 (guard), 0fe75e1 (docs): e2e 1137/0, full suite passes on /bin/bash 3.2. Only everyday change from round 10: `(( n = 1 ))` before a write is now refused (intended).

## Round 11 re-check
The `reviewer` subagent re-checked 15ed708 on 2026-12-14. R11-B1, R11-B2, R11-S1, R11-S3 and K1 re-probe as fixed, and
each new fail-closed stage was checked with a fake awk or sed failing in that stage alone. No wrong blocks from the
nesting pass (430 repository files as heredoc bodies) or the child-shell marking. Awk output identical under BSD awk,
mawk and busybox on 277 inputs. Full suite passes. Five class (b) items went to the register under Hem's 2026-12-13
decision: `docs/known-issues/2026-12-14-shell-guard-crafted-slow-commands-outlast-the-hook.md` (items 1–2) and
`docs/known-issues/2026-12-14-shell-guard-strict-rules-refuse-counters-exported-.md` (items 3–5).

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| R12-A1 | blocking (a) | the rest of R11-B3: inside a trap action, `valof` (`:1557-1558`) returns the parent's value before checking `kid()`, so `g=docs/; trap 'bash -c "echo x > \"\${g}src/lib/y.js\""' EXIT` is allowed |  Fixed in 5ea1b30 (tests 86b4a77 failed first on 15ed708): a trap-action value counts only when `!kid() && ok()`; e2e 1142/0, full suite passes |

## Round 12 re-check: approved
The `reviewer` subagent re-checked 6c5083b on 2026-12-14: **approved**, no class (a) findings left. R12-A1 re-probes as
fixed (also with an `sh -c '…'` inner string); the everyday trap forms stay allowed. The one-line change applies the
same child-shell rule as the non-trap path. Two wording nits in the slow-commands known issue were corrected. Judgment:
much safer than main for this item's problems; every blocking finding from rounds 9 to 12 re-probes as fixed; the class
(b) items are in the register. The full suite passed at 6c5083b in the fixer's run (e2e 1142/0).

