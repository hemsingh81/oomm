# Requirement: Shell guard: run-time targets, bash -c, find -delete, git stash, quoted substitutions, << in arithmetic, nohup/xargs

Known issues (all open, all also on `main`):
- `docs/known-issues/2026-12-11-shell-guard-a-redirect-inside-a-double-quoted-comm.md` (item 1)
- `docs/known-issues/2026-12-11-shell-guard-inside-arithmetic-is-read-as-a-heredoc.md` (item 2)
- `docs/known-issues/2026-12-11-shell-guard-find-delete-and-find-exec-rm-are-not-p.md` (item 3)
- `docs/known-issues/2026-12-11-shell-guard-git-stash-push-is-not-checked.md` (item 4)
- `docs/known-issues/2026-12-11-shell-guard-bash-c-and-sh-c-strings-are-not-read.md` (item 5)
- `docs/known-issues/2026-12-11-shell-guard-a-target-made-when-the-command-runs.md` (item 6)
- `docs/work/2026-12-10-guard-rest/qa.md`, *Observations*: `nohup rm` / `xargs rm` (item 7) and the
  1,000-path docs-only wrong block (item 8)

The umbrella issue `docs/known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md` points
to items 3–6 from its "What's left" list. Previous work on the same code: `docs/work/2026-12-10-guard-gaps/`
and `docs/work/2026-12-10-guard-rest/`.

## Request
Hem, 2026-12-11 (*Context and decisions* in `work.md`):
- **Scope: "All parseable ones."** Fix every parseable open shell guard known issue:
  - a redirect inside a double-quoted `$(…)`;
  - `<<` inside arithmetic;
  - `find -delete` and `-exec rm`;
  - `git stash` push;
  - `bash -c` / `sh -c` strings;
  - run-time targets (`$f`, `$(…)`);
  - `nohup rm` / `xargs rm`;
  - the 1,000-path docs-only wrong block.

  Links made by other programs, and hard links that already exist, stay documented.
- **Run-time target rule: "Refuse if it could hit records."** The guard can't know some targets until the
  command runs. Such a target counts as "could be any file":
  - It is refused while code is blocked.
  - It is refused in every phase when it could reach a `work.md`.
  - The message says to write the path literally (the same rule as `eval`).

## Problem or goal
`template/.oomm/hooks/guard-bash.sh` works out which files a shell command writes. It judges each one with
the edit guard's rule:
- code is blocked until the work item's approvals before `implement` are recorded;
- `docs/` and the process files can always be edited;
- the shell never writes a `work.md`.

Each item below falls into one of two groups:
- **A way past the guard:** a write the guard doesn't see, or misjudges as an allowed file. At implement,
  this includes writes to a `work.md`.
- **A wrong block:** an allowed write that the guard refuses, which costs a retry.

The goal: each row below gives its expected result, so review and QA can check the rows one by one.

## Constraints
- **Compatibility.** Bash 3.2 (macOS `/bin/bash`), and BSD and GNU tools (`docs/engineering/standards.md` §1).
- **Product scope.** Only `template/` is the product. The root `.oomm/` is an older installed copy and isn't
  edited.
- **Performance.** The hook runs before every shell command. Targets carried over from the previous round:
  - read-only commands stay within 5 ms of today;
  - a single-target write stays within 20 ms of today;
  - every new cost is bounded, well under the hook's 30 s limit (`template/.oomm/tools.sh:202`, `:221`,
    `:245`). A hook that times out doesn't block.
- **New refusals are narrow.** A refusal added "in every phase" stays as narrow as still closes the hole.
  `plan.md` lists what each one costs.
- **Backstop.** The guard stays a guard rail. The git pre-commit hook and the PR check remain the backstop.

## Bug details (bug)
- **Fixture.** A repository made from `template/` at `main` (228db7c). `template/` and `tests/` on this branch
  are the same as on `main`. It is built like `tests/e2e.sh`, in a scratch folder outside this repository.
  - **Files:**
    - `src/a.js`, `tests/a.test.js`, `docs/n.md` and `docs/sub/n.md`;
    - a `.gitignore` with `dist/`, `*.log` and `build/`;
    - the first-use detection committed.
  - **Branches:**
    - **main:** no work item for the branch, so **code is blocked**. Item `F-9` of another branch is merged
      in, so `docs/work/` holds a `work.md`.
    - **impl:** feature item `F-1` at `implement`, with spec, plan and implementation plan approved, so
      **code may change**. `docs/work/F-1/notes.md` exists. The records are committed.
  - **Other inputs:**
    - `$E` is a folder outside the fixture holding `list` (one line, `src/a.js`) and the generated patches.
    - `big-docs.patch` changes 1,001 files `docs/big/f<n>.md`.
    - `big-build.patch` changes 1,001 files `build/o<n>.js`, a folder git ignores.
    - `small-docs.patch` changes 999 docs files.
    - `big-mixed.patch` changes 1,000 docs files and `src/a.js`.
    - `big-wm.patch` changes 1,000 docs files and `docs/work/F-1/work.md`.
- **Steps to reproduce.**
  - Feed each command to the fixture's `.oomm/hooks/guard-bash.sh` under `/bin/bash`, as
    `{"tool_input":{"command":…}}` on standard input.
  - Run it from the fixture's folder, with `CLAUDE_PROJECT_DIR` set to that folder.
  - Exit 2 means blocked; exit 0 means allowed.
  - "three lines: a / b / c" means one command made of those lines.
- **Expected and actual.**
  - *Now* is pasted from the runs on 2026-12-11.
  - *After* is the expected result once this item is done.
  - "2, every phase" means 2 on **main** and on **impl**.
  - Rows marked *kept* already behave as expected and must not change.
  - "(Qn)" marks a row whose result depends on a question in `plan.md`. The value shown is the
    recommended answer.

### Item 1: a redirect inside a double-quoted command substitution
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 1.1 | main | `echo "$(echo x > src/a.js)"` | 0 | 2 |
| 1.2 | impl | `echo "$(echo x >> docs/work/F-1/work.md)"` | 0 | 2 |
| 1.3 | main | ``echo "`echo x > src/a.js`"`` | 0 | 2 |
| 1.4 | main | `echo "a $(rm src/a.js) b"` | 0 | 2 |
| 1.5 | impl | `x="$(sed -i "" s/a/b/ docs/work/F-1/work.md)"` | 0 | 2 |
| 1.6 | impl | `echo "$(echo "$(echo x >> docs/work/F-1/work.md)")"` (nested: the inner quotes happen to expose it) | 2 | 2 (kept) |
| 1.7 | main | `echo $(echo x > src/a.js)` (control: unquoted) | 2 | 2 (kept) |
| 1.8 | main | `echo "$(echo x > docs/n.md)"` | 0 | 0 (kept) |
| 1.9 | main | `echo "$(date)" > docs/n.md`, `git commit -m "$(cat docs/n.md)"`, `echo "$(echo 'a > b')"`, `echo "x $(cat src/a.js) y" > /tmp/oomm-o` | 0, 0, 0, 0 | 0, 0, 0, 0 (kept) |

### Item 2: `<<` inside arithmetic (and other `<<` that aren't heredocs)
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 2.1 | impl | three lines: `echo $((1<<x))` / `echo y >> docs/work/F-1/work.md` / `x` | 0 | 2 |
| 2.2 | main | three lines: `echo $((1<<x))` / `echo y > src/a.js` / `x` | 0 | 2 |
| 2.3 | impl | three lines: `(( a = 1 << EOF ))` / `echo y >> docs/work/F-1/work.md` / `EOF` | 0 | 2 |
| 2.4 | impl | three lines: `x=$[1<<y]` / `echo y >> docs/work/F-1/work.md` / `y` | 0 | 2 |
| 2.5 | impl | three lines: `for (( i=1<<k; i<9; i++ )); do :; done` / `echo y >> docs/work/F-1/work.md` / `k` | 0 | 2 |
| 2.6 | main | `echo $((1<<2)) > docs/n.md`, `echo $((1<<2))` | 0, 0 | 0, 0 (kept) |
| 2.7 | main | `echo $((1<<2)) > src/a.js` | 2 | 2 (kept) |
| 2.8 | main | three lines: `cat > docs/n.md <<EOF` / `$((1<<2))` / `EOF` | 0 | 0 (kept) |
| 2.9 | main | three lines: `cat <<EOF > /tmp/oomm-o` / `echo x > src/a.js` / `EOF` (the body is text) | 0 | 0 (kept) |
| 2.10 | main | three lines: `cat <<EOF > src/a.js` / `x` / `EOF` | 2 | 2 (kept) |
| 2.11 | main | three lines: `echo $((1<<x)); cat <<EOF > /tmp/oomm-o` / `echo x > src/a.js` / `EOF` | 0 | 0 (kept; today only because the lines after `<<x` are dropped) |
| 2.12 | main | four lines: `git commit -m "$(cat <<EOF` / `msg` / `EOF` / `)"` (the usual AI commit) | 0 | 0 (kept: a heredoc inside `$( )` in double quotes is a real heredoc) |
| 2.13 | main | three lines: `cat <<-EOF > docs/n.md` / `<tab>x` / `<tab>EOF` | 0 | 0 (kept) |
| 2.14 | impl | three lines: `echo "a <<EOF"` / `echo y >> docs/work/F-1/work.md` / `EOF` | 0 | 2 (Q6) |
| 2.15 | impl | three lines: `echo 'a <<EOF'` / `echo y >> docs/work/F-1/work.md` / `EOF` | 0 | 2 (Q6) |
| 2.16 | impl | three lines: `cat <<<word` / `echo y >> docs/work/F-1/work.md` / `word` (a here-string) | 0 | 2 (Q6) |
| 2.17 | impl | three lines: `true # <<EOF` / `echo y >> docs/work/F-1/work.md` / `EOF` (a comment) | 0 | 2 (Q6) |

### Item 3: `find -delete` and `find -exec`
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 3.1 | main | `find src -name '*.js' -delete` | 0 | 2 |
| 3.2 | impl | `find docs/work/F-1 -name work.md -delete`, `find docs/work/F-1 -name 'w*' -delete` | 0, 0 | 2, 2 |
| 3.3 | main | `find src -name '*.js' -exec rm {} +`, `find src -name '*.js' -exec rm -f {} \;`, `find src -name '*.js' -execdir rm {} \;` | 0, 0, 0 | 2, 2, 2 |
| 3.4 | impl | `find docs -name work.md -exec rm {} \;` | 0 | 2 |
| 3.5 | impl | `find docs/work -name 'F-*' -type d -exec rm -rf {} +` | 0 | 2 |
| 3.6 | impl | `find docs/work/F-1 -name '*.md' -exec sed -i '' s/a/b/ {} +` | 0 | 2 |
| 3.7 | main | `find . -fprint src/a.js` (GNU find writes the list to that file) | 0 | 2 |
| 3.8 | main | `find src -name '*.js' -exec sh -c 'echo x > "$1"' _ {} \;` (with item 5) | 0 | 2 |
| 3.9 | main | `find . -name '*.md'`, `find . -name node_modules -prune -o -name '*.md' -print`, `find . -type f -exec grep -l foo {} +` | 0, 0, 0 | 0, 0, 0 (kept) |
| 3.10 | main, impl | `find . -name '*.pyc' -delete`, `find . -name '*.log' -delete` (only ignored files, or none, match) | 0, 0 | 0, 0 (kept) |
| 3.11 | main | `find docs -name '*.tmp' -delete` | 0 | 0 (kept) |
| 3.12 | impl | `find docs/work/F-1 -name '*.txt' -delete`, `find src -name '*.js' -delete` | 0, 0 | 0, 0 (kept) |

### Item 4: `git stash` (push)
Each group of rows starts from the state it names, and the state is undone afterwards.

| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 4.1 | impl | an uncommitted change to `docs/work/F-1/work.md`: `git stash`, `git stash push`, `git stash save wip`, `git stash -k` | 0, 0, 0, 0 | 2, 2, 2, 2 |
| 4.2 | impl | the same change: `git stash -u`, `git stash push -- docs/work/F-1/work.md` | 0, 0 | 2, 2 |
| 4.3 | impl | the same change: `git stash push -- src`, `git stash push -m wip -- docs/work/F-1/notes.md` | 0, 0 | 0, 0 (kept) |
| 4.4 | impl | nothing uncommitted: `git stash` | 0 | 0 (kept) |
| 4.5 | main | an uncommitted change to `src/a.js`: `git stash` (it rewrites `src/a.js`) | 0 | 2 (Q9) |
| 4.6 | main | the same change: `git stash push -- docs` | 0 | 0 (kept) |
| 4.7 | main | only `docs/n.md` changed: `git stash` | 0 | 0 (kept) |
| 4.8 | main | an untracked `docs/work/N1/work.md`: `git stash -u`, `git stash --include-untracked` | 0, 0 | 2, 2 |
| 4.9 | main | the same: `git stash` (untracked files stay) | 0 | 0 (kept) |
| 4.10 | main | `git stash list`, `git stash show -p`, `git stash drop`, `git stash create`, `git stash clear` | 0 ×5 | 0 ×5 (kept) |

### Item 5: `bash -c` and `sh -c` strings
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 5.1 | main | `bash -c 'echo x > src/a.js'` | 0 | 2 |
| 5.2 | impl | `bash -c 'echo x >> docs/work/F-1/work.md'` | 0 | 2 |
| 5.3 | impl | `sh -c "sed -i '' s/a/b/ docs/work/F-1/work.md"` | 0 | 2 |
| 5.4 | main | `bash -lc 'rm src/a.js'`, `bash -e -c 'echo x > src/a.js'` | 0, 0 | 2, 2 |
| 5.5 | impl | `sudo sh -c 'echo x >> docs/work/F-1/work.md'` | 0 | 2 |
| 5.6 | impl | `bash -c "bash -c 'echo x >> docs/work/F-1/work.md'"` (nested) | 0 | 2 |
| 5.7 | impl | `zsh -c 'rm -rf docs/work/F-1'` | 0 | 2 |
| 5.8 | main | `bash -c 'cd docs && echo x > ../src/a.js'` | 0 | 2 |
| 5.9 | main | `bash -c 'eval "echo x > src/a.js"'` | 0 | 2, every phase (eval) |
| 5.10 | main | `bash -c 'echo x > $1' _ src/a.js` | 0 | 2, every phase (item 6: `$1`) |
| 5.11 | main, impl | `bash -c "$CMD"` (a string made when the command runs) | 0, 0 | 2, 2 (new refusal, like `eval`) |
| 5.12 | main | `bash -c $'echo x > src/a\x2ejs'` (escapes the guard doesn't decode) | 0 | 2, every phase |
| 5.13 | main | `bash -c 'npm test'`, `sh -c 'ls -la'`, `bash -c 'npm test > /tmp/oomm-o 2>&1'`, `bash -c 'echo hi > docs/n.md'`, `bash -c "echo $HOME"`, `bash scripts/x.sh` | 0 ×6 | 0 ×6 (kept) |
| 5.14 | main | three lines: `bash <<EOF` / `echo x > src/a.js` / `EOF` (a shell reading a heredoc) | 0 | 2 (Q5) |
| 5.15 | main | `echo 'echo x > src/a.js' \| sh`, `printf 'echo x > src/a.js' \| bash`, `bash -s < /tmp/oomm-script.sh` | 0, 0, 0 | 0, 0, 0 (Q5: programs, as today) |

### Item 6: targets made when the command runs
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 6.1 | impl | `f=$(ls docs/work/F-1/w*); echo x >> $f` | 0 | 2 |
| 6.2 | impl | `echo x >> $(printf docs/work/F-1/work.md)`, `echo x >> "$(printf docs/work/F-1/work.md)"` | 0, 0 | 2, 2 |
| 6.3 | impl | `f=docs/work/F-1/work.md; echo x >> "$f"` (a plain value, quoted) | 0 | 2 |
| 6.4 | impl | `f=docs/work/F-1/work.md; echo x >> $f` (the known issue's repro: unquoted) | 2 | 2 (kept) |
| 6.5 | impl | `for f in docs/work/*/work.md; do echo x >> "$f"; done` | 0 | 2 |
| 6.6 | impl | `echo x > "$OUT"`, `sed -i "" s/a/b/ "$f"`, `cp /tmp/x "$dest"` (not set in the command) | 0, 0, 0 | 2, 2, 2 |
| 6.7 | impl | `echo x >> "$d/work.md"`, `echo x >> $d/work.md`, `touch docs/work/F-1/$n`, `tee -a "${p:-docs/work/F-1/work.md}" < /dev/null` | 0 ×4 | 2 ×4 |
| 6.8 | impl | `d=$(dirname docs/work/F-1/x); rm -rf "$d"` | 0 | 2 |
| 6.9 | impl | `while read f; do rm "$f"; done < $E/list` | 0 | 2 |
| 6.10 | main | `f=$(echo src/a.js); echo x > $f`, `echo x > "$OUT"` | 2, 2 | 2, 2 (kept: any file while code is blocked) |
| 6.11 | impl | `echo x > "src/$name.js"` (can't be a `work.md`) | 0 | 0 (kept: any file, and code may change) |
| 6.12 | main | `tmp=$(mktemp); echo x > "$tmp"`, `echo x > "$(mktemp)"`, `cat docs/n.md > "$(mktemp -d)/x"` | 2, 2, 2 | 0, 0, 0 (wrong blocks removed) |
| 6.13 | main | `echo x > "$TMPDIR/x"`, `echo x > $TMPDIR/x`, `npm test > "$TMPDIR/oomm-o" 2>&1` | 2, 2, 2 | 0, 0, 0 (wrong blocks removed) |
| 6.14 | main | `echo x > "$HOME/oomm-o"` | 2 | 0 (wrong block removed) |
| 6.15 | main | `out=docs/r.md; echo x > "$out"`, `out=/tmp/oomm-r.txt; npm test > "$out" 2>&1` | 2, 2 | 0, 0 (wrong blocks removed) |
| 6.16 | main | `echo x > "docs/notes-$(date +%F).md"` | 2 | 0 (wrong block removed) |
| 6.17 | main | `echo x > "$(git rev-parse --show-toplevel)/docs/n.md"`, `echo x > "$PWD/docs/n.md"`, `echo x > "$(pwd)/docs/n.md"` | 2, 2, 2 | 0, 0, 0 (wrong blocks removed) |
| 6.18 | main | `echo x > "/tmp/oomm-$name.log"` | 2 | 0 (Q1) |
| 6.19 | impl | `cp x "$TMPDIR/$f"` | 0 | 0 (Q1) |
| 6.20 | main | `echo x > /tmp/oomm-$$.log`, `echo x > docs/n-$RANDOM.md`, `for f in a b; do echo x > /tmp/oomm-$f; done`, `echo "$(date)" > docs/n.md` | 0 ×4 | 0 ×4 (kept) |
| 6.21 | impl | `tmp=$(mktemp); echo x >> "$tmp"`, `for f in src/*.js; do sed -i "" s/a/b/ "$f"; done`, `for f in docs/work/F-1/*.md; do wc -l "$f"; done` | 0, 0, 0 | 0, 0, 0 (kept) |
| 6.22 | main | `for f in src/*.js; do cp "$f" /var/tmp/; done` | 0 | 0 (kept) |
| 6.23 | impl | `git ls-files '*.orig' \| xargs rm`, `sed -i '' s/a/b/ $(grep -rl a src)`, `rm -rf "$BUILD_DIR"`, `echo x > "$1"`, `echo x > "out-$n.md"` | 0 ×5 | 2 ×5 (new wrong blocks: the cost of the decided rule; plan *Refused in every phase*, Q3) |

### Item 7: `nohup`, `xargs` (and other wrappers)
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 7.1 | main | `nohup rm src/a.js` | 0 | 2 |
| 7.2 | impl | `nohup rm -rf docs/work/F-1 &` | 0 | 2 |
| 7.3 | main | `xargs rm < $E/list` | 0 | 2, every phase (Q4) |
| 7.4 | impl | `echo docs/work/F-1/work.md \| xargs rm` | 0 | 2 |
| 7.5 | impl | `git ls-files docs \| xargs sed -i '' s/a/b/` | 0 | 2 |
| 7.6 | main | `xargs -I{} cp {} src/ < $E/list` | 0 | 2 |
| 7.7 | impl | `printf '%s\n' docs/work/F-1/work.md \| xargs -I{} sh -c 'echo x >> {}'` | 0 | 2 |
| 7.8 | main | `find src -name '*.js' -print0 \| xargs -0 rm`, `git ls-files src \| xargs -0 rm -f` | 0, 0 | 2, 2 |
| 7.9 | main | `nohup npm test &`, `nohup npm test > /tmp/oomm-o 2>&1 &`, `git ls-files \| xargs grep foo`, `xargs -n1 echo < $E/list`, `find . -name '*.md' \| xargs wc -l` | 0 ×5 | 0 ×5 (kept) |
| 7.10 | main | `nice -n 5 rm src/a.js`, `nice rm src/a.js`, `timeout 5 rm src/a.js`, `sudo -u root rm src/a.js`, `env -i rm src/a.js`, `command -p rm src/a.js`, `time -p rm src/a.js`, `stdbuf -oL sed -i '' s/a/b/ src/a.js`, `exec -a x rm src/a.js` | 0 ×9 | 2 ×9 (Q7) |
| 7.11 | main | `sudo rm src/a.js`, `env FOO=1 rm src/a.js` (control) | 2, 2 | 2, 2 (kept) |

### Item 8: more than 1,000 paths
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 8.1 | main | `git apply $E/big-docs.patch`, `patch -p1 < $E/big-docs.patch` (1,001 docs files) | 2, 2 | 0, 0 (wrong block removed) |
| 8.2 | main | `git apply $E/big-build.patch` (1,001 untracked, git-ignored files) | 2 | 0 (wrong block removed) |
| 8.3 | main | `git apply $E/small-docs.patch` (999 docs files) | 0 | 0 (kept) |
| 8.4 | main | `git apply $E/big-mixed.patch` (1,000 docs files and `src/a.js`) | 2 | 2 (kept) |
| 8.5 | impl | `git apply $E/big-wm.patch` (1,000 docs files and F-1's `work.md`) | 2 | 2 (kept) |
| 8.6 | impl | `git apply $E/big-mixed.patch` | 0 | 0 (kept) |

- **Evidence.** The exit codes above are pasted from the probe runs of 2026-12-11 (five probe files, one line
  per command).
- **Current costs.** Mean of 10 hook calls on the same fixture, fastest in brackets. Each figure includes
  about 8 ms for the timestamps.

  | Command | Mean (fastest) |
  |---------|----------------|
  | `ls -la src` | 74 ms (69) |
  | `git status` | 72 ms (67) |
  | `nohup npm test &` | 71 ms (66) |
  | `find . -name '*.md'` | 71 ms (69) |
  | `git ls-files \| xargs grep foo` | 65 ms (63) |
  | `bash -c 'npm test'` | 71 ms (67) |
  | `echo $((1<<2))` | 75 ms (72) |
  | `git stash list` | 94 ms (87) |
  | `echo x > docs/n.md` | 115 ms (111) |
  | `echo "$(date)" > docs/n.md` | 120 ms (110) |
  | `echo x > src/a.js` | 211 ms (194) |
  | `rm -rf dist` | 128 ms (119) |
  | `sed -i '' s/a/b/ docs/n.md` | 120 ms (115) |
  | `git checkout main` | 111 ms (107) |
- **Environment / version.** macOS 27.2.1 (Darwin 27.2.0, APFS, case-insensitive), `/bin/bash` 3.2.57,
  git 2.54.0, `template/` at `main` 228db7c (package 1.2.8 plus Unreleased).
- **Fixture artifact.** The scratch fixture lived under `/tmp`. So `cp "$f" /tmp/` was refused ("the
  repository folder holds work items"): with a source the guard can't read, the destination folder itself
  is a target, and `/tmp` contains the fixture. Row 6.22 uses `/var/tmp/` for that reason. The same thing
  happens to any project that lives under its temp folder. `tests/e2e.sh` puts its repository under
  `$TMPDIR`, so new e2e cases must not copy into `$TMPDIR/` itself.

### What the reproduction adds to the known issues
- **Item 6: the known issue's repro is already blocked, and the real hole is wider.**
  - The repro `f=docs/work/F-1/work.md; echo x >> $f` exits 2 today (6.4): plain values set in the same
    command are substituted (`guard-bash.sh:79-85`).
  - The hole is a quoted variable, `"$f"` (6.3). The quote masking (`:44-77`) turns any double-quoted word
    holding `$` into `"_Q_"`. That counts as "any file" (`:342`, `:1341-1343`), never a `work.md`.
  - The same masking makes everyday commands **wrong blocks today** while code is blocked (6.12–6.18):
    - `> "$tmp"` after `tmp=$(mktemp)`;
    - `> "$(mktemp)"`;
    - `> "$TMPDIR/x"`;
    - `> "$HOME/x"`;
    - `> "$out"` with `out` set to a docs path;
    - `> "$(git rev-parse --show-toplevel)/docs/x"`.
  - The known issue's reason for not fixing it ("refusing every expanded target would also block `> "$tmp"`
    and `> "$(mktemp)"`") understates today's cost: those are already blocked while code is blocked.
- **Item 2 is wider than arithmetic.** The heredoc pass (`:37-43`) doesn't track quotes or comments, and it
  reads `<<<word` (a here-string) as a heredoc named `word`. So `echo "a <<EOF"`, `echo 'a <<EOF'`,
  `cat <<<word` and `# <<EOF` each hide the lines that follow (2.14–2.17), in every phase. Plan question
  Q6 asks whether to fix them here.
- **Item 3 also covers `-execdir`, `-ok`, `-fprint`, and shell strings in `-exec`** (3.3, 3.7, 3.8).
  Judging `find` by the files it matches, not by its start folders, avoids the cost the previous round
  feared: `find . -name '*.pyc' -delete` is allowed in every phase when only ignored files match (3.10).
- **Item 5: a string made at run time (`bash -c "$CMD"`) can't be read at all** (5.11), like `eval`.
  - A shell can also read its script from a heredoc, a pipe or a file (5.14, 5.15).
  - The heredoc body is in the command, so it can be read. A pipe or a file are programs, as today
    (Q5).
- **Item 7 is wider than `nohup`.** Wrappers that take options hide the command after them, in every
  phase (7.10): `nice -n 5`, `timeout 5`, `sudo -u root`, `env -i`, `command -p`, `time -p`, `stdbuf -oL`,
  `exec -a x`. Bare `nice`, which takes no option, is missed too. Only `sudo`, `command`, `builtin`, `env`,
  `exec` and `time` without options are skipped today (`:633-641`). Plan question Q7 asks whether to fix
  this here.
- **Item 8 also blocks ignored output** (8.2), not only docs.

## Open questions
Each is in `plan.md`, *Questions*, with options and a recommendation.

| # | Question | Answer |
|---|----------|--------|
| 1 | Item 6: a run-time name after a folder outside the repository (`/tmp/$name.log`, `"$TMPDIR/$f"`): treat it as staying in that folder (Q1)? | |
| 2 | Item 6: which values the guard works out itself (Q2): quoted plain variables, `$TMPDIR`, `$PWD`, `$(pwd)`, `$(git rev-parse --show-toplevel)`, `$(mktemp)`, values that can't hold a `/`, and `for` loop variables? | |
| 3 | Item 6: refuse the output of file-listing commands (`$(grep -rl …)`, `git ls-files \| xargs …`) as decided, or read it as "files under the folders they name" (Q3)? | |
| 4 | Item 7: `xargs` reading a list file (`xargs rm < list`) is unknown like a pipe, or the guard reads the file (Q4)? | |
| 5 | Item 5: a shell reading a heredoc, a pipe or a script file (Q5)? | |
| 6 | Item 2: fix the other `<<` that hide lines (quotes, here-strings, comments) here (Q6)? | |
| 7 | Item 7: wrappers with options (`nice -n`, `timeout`, `sudo -u`, `env -i` …) here (Q7)? | |
| 8 | Item 8: drop docs and ignored paths over the cap, or judge every path exactly (Q8)? | |
| 9 | Item 4: `git stash` that would revert code while code is blocked: blocked, or only `work.md` refused (Q9)? | |
