# Review: Shell guard run-time targets

## Round 1: changes required
The `reviewer` subagent reviewed 6155dcf on 2026-12-12. Full suite passes (e2e 815/0); shellcheck is not
installed locally, so CI checks it. Probes ran in a scratch fixture, branch hook vs `main`'s.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| B1 | blocking | `find … -exec rm -rf {} +` without `-type d` never lists folders (`guard-bash.sh:920` pattern needs a second `" -"`), so `find docs/work -name F-1 -exec rm -rf {} +` removes an item folder in every phase | |
| S1 | should-fix | `find` tests after an action are taken as filters (`find docs/work/F-1 -delete -name '*.txt'` deletes everything) | |
| S2 | should-fix | `find` starts `~…`, `$HOME/…`, `~+` and unknown starts are judged one level deep, not recursively | |
| S3 | should-fix | `-c` string skipped for `"bash" -c`, `b\ash -c`, `bash -c --`, `--rcfile`/`--init-file`, `/usr/bin/env bash -c` | |
| S4 | should-fix | wrappers given by path or with a backslash (`/usr/bin/env`, `/usr/bin/nohup`, `\nohup`, `/usr/bin/xargs`) aren't skipped | |
| S5 | should-fix | long wrapper options with a separate value (`sudo --user root`, `timeout --signal KILL 5`, `xargs --max-procs 4`) aren't skipped | |
| S6 | should-fix | GNU `time -o <file>` is never a target (fast-path regex at `:530` needs two spaces; `/usr/bin/time` not matched), though docs say it is | |
| S7 | should-fix | `IFS= read -r f` (prefix assignment) doesn't make `f` unknown, so its earlier plain value is used | |
| S8 | should-fix | regression: `"$TMP"DIR` is unquoted to `$TMPDIR` and resolved outside the repository (`flush_dq :376`) | |
| S9 | should-fix | over 1,000 paths, a path that is itself a symlink isn't checked (`cap_rest :828-830`) | |
| S10 | should-fix | `echo "$(date)" > docs/n.md` is +22 to +25 ms over `main`, past the 20 ms target | |
| N1 | nit | an assignment after the use is still substituted (`echo x >> "$f"; f=docs/n.md`) | |
| N2 | nit | `oomm.sh drift` flags the closed known issue `2026-12-09-shell-guard-resolves-relative-paths-…` (historical line reference); say so at release | |
| N3 | nit | other wrappers (`chronic`, `ionice`, `flock`, `caffeinate`, `watch`, `parallel`) aren't listed as a residual | |
