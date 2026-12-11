# Requirement: Shell guard: remaining gaps (git rm/clean/reset/mv, pathspec-from-file, tracked ignored files, Kelvin, U+0001, braces, sed redirects)

Known issue: `docs/known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md` (open items 5,
9–14 and 16–19). Previous work on the same code: `docs/work/2026-12-10-guard-gaps/`.

## Request
Hem, 2026-12-10: "fix the remaining shell guard known issues". Scope ("Fixable + block the rest", *Context
and decisions* in `work.md`):
- fix items 11, 13, 14, 16, 17, 18 and 19;
- refuse the forms the guard can't see (items 5, 9 and 12) outright in every phase, accepting that some
  legitimate commands are blocked;
- item 10 stays as decided on 2026-12-10 (allowed once code may change) unless the plan argues otherwise;
- item 11: parse the path operands of `git rm`, `git clean`, `git reset --hard` and `git mv` like `git
  checkout`/`restore`; `git clean` and `git reset --hard` with no paths count as the whole repository (code).

## Problem or goal
`template/.oomm/hooks/guard-bash.sh` lists the files a shell command writes and judges each one with the edit
guard's rule: code is blocked until the work item's approvals before `implement` are recorded, `docs/` and the
process files are always editable, and a `work.md` is never written by the shell (its phase and approvals
change only through `oomm.sh`). Each open item either lets a write through that should be judged (a way past the
guard), or blocks a write that is allowed (a wrong block that costs a retry). Goal: each row below gives its
expected result, so review and QA can check them one by one.

## Constraints
- Bash 3.2 (macOS `/bin/bash`) and BSD and GNU tools (`docs/engineering/standards.md` §1).
- Only `template/` is the product; the root `.oomm/` is an older installed copy and isn't edited.
- The hook runs before every shell command: read-only commands stay on the fast path
  (`guard-bash.sh:80`), a single-target write costs no more than 20 ms more than today, and every new cost
  is bounded. The hook's limit is 30 s (`template/.oomm/tools.sh:202`, `:221`, `:245`), and a hook that
  times out doesn't block (review round 3 of `docs/work/2026-12-10-guard-gaps/`).
- Refusals added "in every phase" stay as narrow as still closes the hole; `plan.md` lists what each one
  costs.
- It stays a guard rail: the git pre-commit hook and the PR check remain the backstop for hand approvals and
  tier changes.

## Bug details (bug)
- **Fixture.** A repository made from `template/` at 62bce13 (`guard-bash.sh` unchanged since 5e75364, as on
  `main`), like `tests/e2e.sh`: `src/a.js`, `tests/a.test.js`, `docs/sub/n.md`, `.gitignore` with `dist/` and
  `*.log`, and `src/keep.log` and `dist/keep.js` committed with `git add -f`. Three branches:
  - **main**: no work item for the branch (an item `F-9` of another branch is in `docs/work/`), so **code is
    blocked**;
  - **impl**: feature item `F-1` at `implement`, spec, plan and implementation plan approved, so **code may
    change**;
  - **tq**: test-tier item `Q-1`, so only test files may change.

  `$R` is the fixture's absolute path, `$E` a folder outside it holding a `work.md`, the two patches and
  `list.txt`, and `stash@{0}` holds a
  change to `docs/work/F-1/work.md`. `<K>` is U+212A KELVIN SIGN, `<ſ>` U+017F LATIN SMALL LETTER LONG S,
  `<01>` a raw U+0001 byte, and `<64>` the 64-word brace list `docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md`
  (it uses the command's whole brace budget). `wm.patch` changes `docs/work/F-1/work.md`; `docs.patch`
  changes `docs/sub/n.md` (the guard doesn't open patch files today, so *Now* is the same for any patch).
- **Steps to reproduce.** Feed each command as `{"tool_input":{"command":…}}` on standard input to the
  fixture's `.oomm/hooks/guard-bash.sh` under `/bin/bash`, from the repository folder, with
  `CLAUDE_PROJECT_DIR` set to it. 2 = blocked, 0 = allowed.
- **Expected and actual.** *Now* is pasted from the runs on 2026-12-10. *After* is the expected result once
  this item is done; "2, every phase" means 2 on **main** and on **impl**. Rows marked *kept* already behave
  as expected and must not change.

### Item 5: a `cd` (or a write) the guard can't see
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 5.1 | main | `cd docs; echo x > ../src/a.js` (control: a visible `cd`) | 2 | 2 (kept) |
| 5.2 | main | `eval 'cd docs'; echo x > ../src/a.js` | 0 | 2, every phase |
| 5.3 | main | `eval 'echo x > src/a.js'` | 0 | 2, every phase |
| 5.4 | impl | `eval 'echo x >> docs/work/F-1/work.md'` | 0 | 2 |
| 5.5 | main | ``` `echo cd` docs; echo x > ../src/a.js ``` (control: `cd` is in the text) | 2 | 2 (kept) |
| 5.6 | main | ``` `printf c`d docs; echo x > ../src/a.js ``` | 0 | 2, every phase |
| 5.7 | main | `$(printf c)d docs; echo x > ../src/a.js` | 0 | 2, every phase |
| 5.8 | main | `x=c; $x"d" docs; echo x > ../src/a.js` | 0 | 2, every phase |
| 5.9 | main | `${1}d docs; echo x > ../src/a.js` | 0 | 2, every phase |
| 5.10 | main | `$'\x63d' docs; echo x > ../src/a.js` | 0 | 2, every phase |
| 5.11 | impl | `$(printf c)d docs/work/F-1 && echo x >> work.md` | 0 | 2 |
| 5.12 | main | `z docs && echo x > ../src/a.js` (`z`: a shell function, like zoxide's) | 0 | 2 |
| 5.13 | impl | `z docs/work/F-1 && echo x >> work.md` | 0 | 2 |
| 5.14 | main | `source ./env.sh && echo x > ../src/a.js`, and the same with `. ./env.sh` | 0, 0 | 2, 2 |
| 5.15 | impl | `source ./env.sh && echo x > ../src/a.js` (code may change) | 0 | 0 (kept: "any file", as after a `cd`) |
| 5.16 | main | `z docs` (nothing written) | 0 | 0 (kept) |
| 5.17 | main | `source .venv/bin/activate && pytest > /tmp/oomm-out.txt` (absolute target) | 0 | 0 (kept) |
| 5.18 | main | `"$(git rev-parse --show-toplevel)"/scripts/x.sh > /tmp/oomm-o`, `$HOME/bin/tool > /tmp/oomm-o` | 0, 0 | 0, 0 (kept) |
| 5.19 | main | `echo $(date) > docs/n.md`, `arr=(a b); echo x > docs/n.md`, `f() { :; }; echo x > docs/n.md` | 0, 0, 0 | 0, 0, 0 (kept) |
| 5.20 | main | `eval "$(ssh-agent -s)"`, `$EDITOR docs/n.md` (the cost of rows 5.2 and 5.6–5.10) | 0, 0 | 2, 2 (new wrong blocks; plan *Refused in every phase*) |

Rows 5.12–5.15 depend on plan question Q1 (count these as a `cd`, recommended, or refuse them outright).

### Item 9: a link or folder made earlier in the same command
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 9.1 | main | `ln -s $R /tmp/oomm-l9 && echo x > /tmp/oomm-l9/src/a.js` | 0 | 2, every phase |
| 9.2 | main | `ln -s ../src docs/l9 && echo x > docs/l9/a.js` | 0 | 2, every phase |
| 9.3 | main | `ln -s $R/src /tmp/oomm-l9d && cp /tmp/x /tmp/oomm-l9d/` | 0 | 2, every phase |
| 9.4 | impl | `ln -s $R/docs/work/F-1 /tmp/oomm-l9b && echo x >> /tmp/oomm-l9b/work.md` | 0 | 2 |
| 9.5 | main | `ln $R/src/a.js /tmp/oomm-h9 && echo x >> /tmp/oomm-h9` (a hard link) | 0 | 2 |
| 9.6 | main | `ln $R/src/a.js /tmp/oomm-h9` (later writes to the link change `src/a.js`) | 0 | 2 |
| 9.7 | impl | `ln docs/work/F-1/work.md /tmp/oomm-h9c` | 0 | 2 |
| 9.8 | impl | `ln $R/docs/work/F-1/work.md /tmp/oomm-h9b && echo x >> /tmp/oomm-h9b` | 0 | 2 |
| 9.9 | impl | `mkdir -p docs/work/N8 && cp $E/work.md docs/work/N8` (creates `docs/work/N8/work.md`) | 0 | 2 |
| 9.10 | main | `mkdir -p /tmp/oomm-o && echo x > /tmp/oomm-o/log` | 0 | 0 (kept) |
| 9.11 | main | `ln -s $R/docs /tmp/oomm-d && ls /tmp/oomm-d`, `ln -s /tmp/oomm-a /tmp/oomm-b` | 0, 0 | 0, 0 (kept) |
| 9.12 | main | `cp docs/sub/n.md docs/b.md && echo x >> docs/b.md` (a copy, not a link) | 0 | 0 (kept) |

### Item 10: folder forms after a `cd`
Decided 2026-12-10: allowed once code may change. The plan recommends a narrow change (question Q3); the
*After* column shows the decision as it stands, then the result if Q3 is accepted.

| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 10.1 | main | `cd docs/work && rm -rf F-9` | 2 | 2 (kept) |
| 10.2 | impl | `cd docs/work && rm -rf F-1` | 0 | 0 / 2 with Q3 |
| 10.3 | impl | `cd docs/work && mv $E G-9` | 0 | 0 / 2 with Q3 |
| 10.4 | impl | `cd docs/work/F-1 && cp -R $E/. .` | 0 | 0 / 2 with Q3 |
| 10.5 | impl | `cd docs/work/F-1 && rm -rf ../F-1`, `cd docs && rm -rf work` | 0, 0 | 0, 0 / 2, 2 with Q3 |
| 10.6 | impl | `cd build && rm -rf out` | 0 | 0 (kept) |

### Item 11: commands that change files without naming them
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 11.1 | main | `git rm src/a.js`, `git rm -q -- src/a.js` | 0, 0 | 2, 2 |
| 11.2 | main | `git rm --cached src/a.js`, `git rm -n src/a.js` (index only, dry run) | 0, 0 | 0, 0 (kept) |
| 11.3 | main | `git rm -r docs/work/F-9` | 0 | 2, every phase |
| 11.4 | impl | `git rm docs/work/F-1/work.md`, `git rm -r -q docs/work/F-1`, `git rm -r docs` | 0, 0, 0 | 2, 2, 2 |
| 11.5 | impl | `git rm docs/work/F-1/notes.md` | 0 | 0 (kept) |
| 11.6 | main | `git mv src/a.js src/b.js` | 0 | 2 |
| 11.7 | main | `git mv docs/sub/n.md docs/sub/m.md` | 0 | 0 (kept) |
| 11.8 | impl | `git mv docs/work/F-1 docs/work/G-1` | 0 | 2 |
| 11.9 | impl | `git mv src/a.js src/b.js` | 0 | 0 (kept) |
| 11.10 | main | `git clean -fd`, `git clean -fdx`, `git clean -f src` | 0, 0, 0 | 2, 2, 2 |
| 11.11 | main | `git clean -n`, `git clean -fdn` (dry run) | 0, 0 | 0, 0 (kept) |
| 11.12 | main | `git clean -fd docs` (no untracked `work.md`) | 0 | 0 (kept) |
| 11.13 | impl | `git clean -fd`, `git clean -fd docs`, with an untracked new item `docs/work/N1/work.md` | 0, 0 | 2, 2 |
| 11.14 | impl | `git clean -fd` with no untracked `work.md` | 0 | 0 (kept) |
| 11.15 | main | `git reset --hard`, `git reset --hard HEAD~1` | 0, 0 | 2, 2 |
| 11.16 | main | `git reset --merge HEAD~1` | 0 | 2 (**Assumption:** `--merge` and `--keep` write files like `--hard`) |
| 11.17 | main | `git reset --soft HEAD~1`, `git reset HEAD~1` (no file written) | 0, 0 | 0, 0 (kept) |
| 11.18 | impl | `git reset --hard` with an uncommitted change to `docs/work/F-1/work.md` | 0 | 2 |
| 11.19 | impl | `git reset --soft HEAD~1` | 0 | 0 (kept) |
| 11.20 | impl | `git apply $E/wm.patch`, `patch -p1 < $E/wm.patch`, `git am $E/wm.patch` | 0, 0, 0 | 2, 2, 2 |
| 11.21 | impl | `git apply $E/docs.patch` | 0 | 0 (kept) |
| 11.22 | main | `git apply $E/docs.patch`, `patch -p1 < $E/docs.patch` (a docs-only patch) | 2, 2 | 0, 0 (wrong block removed) |
| 11.23 | impl | `git diff HEAD~1 \| git apply` (patch from a pipe: the guard can't read it) | 0 | 2, every phase (Q4) |
| 11.24 | impl | `git stash pop`, `git stash apply stash@{0}` (the stash changes F-1's `work.md`) | 0, 0 | 2, 2 |
| 11.25 | main | `git stash pop` | 2 | 2 (kept; now because of the `work.md` in the stash) |

### Item 12: zsh glob syntax beyond `* ? [ ] { }` and `**`
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 12.1 | impl | `echo x >> docs/work/F-1/work.md(.)`, `sed -i '' s/a/b/ docs/work/F-1/(#i)WORK.md` | 2, 2 | 2, 2 (kept) |
| 12.2 | impl | `cp $E/work.md docs/work/(F-1)/`, `cp $E/work.md docs/work/(F-1\|x)/` | 0, 0 | 2, 2 |
| 12.3 | impl | `rm -rf docs/work/(F-1\|x)` | 2 | 2 (kept) |
| 12.4 | impl | `echo x >> docs/work/F-1/w(o)rk.md`, `echo x >> docs/work/F-1/@(work).md` | 0, 0 | 2, 2 |
| 12.5 | impl | `echo x >> docs/work/F-1/wor#k.md` (EXTENDED_GLOB: `r#` is zero or more `r`) | 0 | 2 |
| 12.6 | impl | `echo x >> docs/work/F-1/^plan.md` (EXTENDED_GLOB: anything but `plan.md`) | 0 | 2 |
| 12.7 | impl | `echo x >> docs/work/F-1/work.md~x`, `echo x >> docs/work/F-1/w*~x` (`~`: except) | 0, 0 | 2, 2 |
| 12.8 | impl | `rm -rf docs/work/F-<->`, `rm -rf docs/work/<->` (zsh numeric range, on by default) | 0, 0 | 2, 2 |
| 12.9 | impl | `echo x >> docs/work/F-<->/work.md` | 0 | 2 |
| 12.10 | impl | `echo x >> docs/work/F-1/[w]ork.md`, `rm -rf docs/work/F-?`, `rm -rf docs/wor?` | 2, 2, 2 | 2, 2, 2 (kept) |

### Item 13: `--pathspec-from-file`
`list.txt` names `src/a.js`.

| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 13.1 | main | `git restore --pathspec-from-file=$E/list.txt`, `git restore --pathspec-from-file $E/list.txt` | 0, 0 | 2, 2 |
| 13.2 | main | `git checkout --pathspec-from-file=- < $E/list.txt` | 2 | 2 (now for the right reason: today `<` is read as a path) |
| 13.3 | impl | `git restore --pathspec-from-file=$E/list.txt` with an uncommitted change to F-1's `work.md` | 0 | 2 |
| 13.4 | impl | `git restore .` with the same change (control) | 2 | 2 (kept) |

### Item 14: a tracked file that matches an ignore rule
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 14.1 | main | `echo x > src/keep.log` (tracked; `*.log` ignored) | 0 | 2 |
| 14.2 | main | `echo x > dist/keep.js` (tracked inside the ignored `dist/`) | 0 | 2 |
| 14.3 | main | `rm -rf dist` (holds a tracked file) | 2 | 2 (kept) |
| 14.4 | main | `echo x > src/new.log`, `echo x > dist/new.js`, `rm -rf dist/new` (untracked, ignored) | 0, 0, 0 | 0, 0, 0 (kept) |

### Item 16: a new `work.md` spelled with a letter the file system folds
On APFS (case-insensitive) `<K>` is `k` and `<ſ>` is `s`.

| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 16.1 | main, impl | `mkdir docs/work/N8; echo x > docs/work/N8/wor<K>.md` | 0, 0 | 2, every phase |
| 16.2 | main | `echo x > docs/wor<K>/N9/work.md` | 0 | 2, every phase |
| 16.3 | impl | `echo x > doc<ſ>/work/N9/work.md` (on main it is blocked only as code) | 0 | 2, every phase |
| 16.4 | impl | `echo x >> docs/work/F-1/wor<K>.md` (an existing `work.md`) | 2 | 2 (kept) |
| 16.5 | impl | Edit guard (`guard-edit.sh`), a Write to `docs/work/N8/wor<K>.md` or `docs/wor<K>/N9/work.md` | 0, 0 | 2, 2 |
| 16.6 | impl | Edit guard, a Write of `phase: done` to the existing `docs/work/F-1/wor<K>.md` (a hand phase change) | 0 | 2 |
| 16.7 | impl | Edit guard, a Write to `docs/work/N8/work.md` (control) | 2 | 2 (kept) |

### Item 17: a raw U+0001 byte
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 17.1 | impl | `ln -s docs/work/F-1 "a<01>b"; echo x > "a<01>b/work.md"` | 0 | 2 |
| 17.2 | main, impl | `printf 'a<01>b\n' > docs/x.md` | 2, 0 | 2, 2 (every phase, with its own message) |

### Item 18: `..` inside a brace list the guard doesn't expand
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 18.1 | tq | `tee <64> tests/{../src/a.js,x}` | 0 | 2 |
| 18.2 | impl | `tee <64> src/{x,../docs/work/F-1/work.md}` | 0 | 2 |
| 18.3 | impl | `tee <64> docs/work/F-1/{x,../F-1/work.md}` | 2 | 2 (kept) |
| 18.4 | tq | `tee <64> tests/{x,y}` | 0 | 0 (kept) |

### Item 19: redirect words read as files
| Row | Branch | Command | Now | After |
|-----|--------|---------|-----|-------|
| 19.1 | main | `sed -i '' s/a/b/ docs/x.md 2>/dev/null`, the same with `2> /dev/null` | 2, 2 | 0, 0 |
| 19.2 | main | `cp /tmp/x docs/y.md 2>/dev/null`, `rm -f docs/y.md 2>/dev/null`, `touch docs/y.md 2>/dev/null` | 2, 2, 2 | 0, 0, 0 |
| 19.3 | main | `echo x \| tee docs/y.md >/dev/null`, `git checkout -- docs 2>/dev/null` | 2, 2 | 0, 0 |
| 19.4 | main | `sed -i '' s/a/b/ src/a.js 2>/dev/null` (control) | 2 | 2 (kept) |
| 19.5 | impl | `cp $E/work.md docs/work/F-1/work.md 2>/dev/null`, the same with `>/dev/null` and `> /dev/null` | 0, 0, 0 | 2, 2, 2 |
| 19.6 | impl | `install $E/work.md docs/work/F-1/work.md 2>/dev/null` | 0 | 2 |

- **Evidence:** the exit codes above are pasted from the probe runs of 2026-12-10 (one probe file per item
  and branch, plus the edit guard's JSON inputs for 16.5–16.7). Current single-target costs on the same
  fixture (mean of 10 hook calls, fastest in brackets): `ls -la src` 64 ms (56), `echo x > docs/n.md` 90 ms
  (85), `echo x > src/a.js` 192 ms (158), `git checkout main` 96 ms (83), `rm -rf dist` 156 ms (148),
  `sed -i '' … docs/x.md` 88 ms (86).
- **Environment / version:** macOS (Darwin 25.6, APFS, case-insensitive), `/bin/bash` 3.2.57, git 2.54.0,
  `template/` at 62bce13 (package 1.2.8 plus Unreleased).

### What the reproduction adds to the known issue
- **Item 19 is wider than `sed -i`.** Every verb's operands include redirect words, so `rm`, `touch`, `tee`,
  `cp` and `git checkout` with `2>/dev/null` or `>/dev/null` are wrongly blocked (19.2, 19.3). Worse, `cp`
  and `install` then take the redirect word as the destination, so the real destination is never judged:
  at implement `cp $E/work.md docs/work/F-1/work.md 2>/dev/null` overwrites a `work.md` (19.5, 19.6).
- **Item 16 has two letters, and the edit guard has the gap too.** U+017F LONG S folds to `s` on APFS
  (`doc<ſ>` is `docs`): the known issue says `K` is the only such letter, true for `work.md` but not for
  `docs`. A search of U+0080–U+2FFF, U+A640–U+A7FF, U+FB00–U+FFEF and U+10400–U+1044F found only U+212A and
  U+017F, and no code point APFS ignores inside a name. The edit guard only calls `is_workmd`
  (`guard-edit.sh:30`), so a Write can create `wor<K>.md` in a new item and, worse, add `phase: done` to an
  existing `work.md` spelled with `<K>`, in every phase (16.5, 16.6).
- **Item 12 is wider than the known issue says.** `(` and `)` splitting the word doesn't make zsh groups
  safe: `docs/work/(F-1)/` is read as `docs/work/`, and `w(o)rk.md` as `w`. zsh's numeric ranges (`<->`) are
  on by default, not only with EXTENDED_GLOB, and they break the redirect parse (12.8, 12.9).
- **Item 9 also covers hard links and folders made earlier.** A hard link shares the file, so writing it later,
  in another command, changes the repository file (9.6, 9.7); and `cp x docs/work/N8` after `mkdir
  docs/work/N8` is judged as a file named `N8` (9.9).
- **Item 13:** `--pathspec-from-file <file>` (value as a separate word) reads the file name as a path.

**Found while reproducing, not in the known issue** (all also on `main`; plan question Q6 asks which to take):
- **G1. Writer commands spelled differently.** The fast path (`:80`) and the verb match (`:163-252`) know only
  the bare names, so `\rm`, `/bin/rm`, `/bin/cp`, `/usr/bin/sed`, `\sed` and `s''ed` pass in every phase, a
  `work.md` included: main `\sed -i '' s/a/b/ src/a.js`, `/usr/bin/sed …`, `s''ed …`, `\rm src/a.js`,
  `/bin/rm src/a.js`, `/bin/cp /tmp/x src/a.js` all 0; impl `\sed -i '' s/a/b/ docs/work/F-1/work.md`,
  `\rm -rf docs/work/F-1`, `/bin/rm -rf docs/work/F-1` all 0.
- **G2. A target made when the command runs.** `f=$(ls docs/work/F-1/w*); echo x >> $f`, `echo x >> $(printf
  docs/work/F-1/work.md)` and the same in double quotes: 0 at implement (judged as a file named `$f`, which is
  code). On main they are blocked as code (`f=$(echo src/a.js); echo x > $f`: 2).
- **G3. `bash -c '…'` and `sh -c "…"`:** the string is quoted text, never read (main `bash -c 'echo x >
  src/a.js'`: 0; impl `bash -c 'echo x >> docs/work/F-1/work.md'`: 0).
- **G4. `find … -delete` (or `-exec rm`):** not parsed (main `find src -name '*.js' -delete`: 0; impl `find
  docs/work/F-1 -name work.md -delete`: 0).
- **G5. git's global options hide the subcommand.** `git -C . checkout -- src`, `git -c core.x=y restore src`,
  `git --no-pager checkout -- src` and `git -C $R restore .`: 0 on main, where `git checkout -- src` is 2.
  Item 11's new subcommands would be hidden the same way.
- **G6. `git stash` (push)** reverts uncommitted changes, an `oomm.sh` record included, like `git checkout --
  .`, and `-u` removes untracked files (a new item folder): `git stash`, `git stash -u` are 0 on main.
- **G7. The edit hook reads patch headers in any file tool's text.** `run.sh` `edit_paths`
  (`template/.oomm/hooks/run.sh:87-92`) treats every `+++ b/<path>` line in the tool's arguments as a target,
  a Write's `content` included: writing a patch file whose text names a `work.md` was refused even outside
  the repository while this fixture was built (by the installed copy, which has the same lines). This will
  also bite the e2e cases for item 11 (`plan.md`, *Tests*).

## Open questions
Each is in `plan.md`, *Questions*, with options and a recommendation.

| # | Question | Answer |
|---|----------|--------|
| 1 | Item 5: count a function, alias or `source` as a `cd` rather than refuse it (Q1); refuse every `eval` (Q2)? | |
| 2 | Item 10: keep the 2026-12-10 decision or take the narrow change (Q3)? | |
| 3 | Item 11: refuse patches the guard can't read (Q4); `git reset --merge`/`--keep` like `--hard` (Q7)? | |
| 4 | Item 18: refuse rather than "any file" (Q5)? | |
| 5 | Which of G1–G7 to take here (Q6)? | |
