# Plan: Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders

Revision 1, 2026-12-10. Scope (Hem): known issue items 1, 2, 3, 4, 6, 7 and 8; item 5 stays open. The
reproduction (`requirement.md`) found more forms in the same code paths; this plan covers them too unless
Hem says otherwise (open question 2).

## Context
- `template/.oomm/hooks/guard-bash.sh` masks quoted text and heredocs (`:18-52`), substitutes plain variables
  (`:54-60`), exits early when nothing can write (`:63`), decides whether the command has a `cd` (`:85-87`),
  splits it at `; & | ( )` (`:88`) and lists targets per part: redirects (`:96`), `sed`/`perl -i`
  (`:98-117`), `tee`/`touch`/`truncate`/`rm` (`:118`), the last operand of `cp`/`mv`/`install`/`ln`
  (`:119`), `git checkout`/`restore` operands (`:125-135`). `emit` (`:72-80`) turns relative targets into
  `__ANY_CD__` after a `cd` (`__WORKMD_CD__` for a name ending in `work.md`).
- The main loop (`:144-169`) joins relative targets to `$PWD`, runs `normpath` (`lib.sh:60-71`, text only,
  no disk access), skips anything not matching `"$ROOT"/*`, refuses `^docs/work/[^/]+/work\.md$`, allows
  git-ignored paths, and calls `edit_allowed` (`lib.sh:448`), which exempts `EXEMPT_REGEX` (`lib.sh:24`;
  folders match only with a trailing `/`).
- `ROOT` (`lib.sh:14-18`) is `OOMM_ROOT` when set (`run.sh:22` sets it with a logical `pwd` of the path the
  hook was started through), otherwise git's top level, which is the physical path.
- The edit guard (`guard-edit.sh:19-27`) does the same text comparison and the same case-sensitive
  `work.md` match.

## Root cause (proven)
Each was reproduced against `main` e955ac7 under `/bin/bash` 3.2 (`requirement.md`).
1. **Redirect forms.** `:88` splits the command at every `|` and `&` before the redirect pattern (`:96`)
   runs, so `>|`, `>>|` and `>&file` lose their target (`echo x >` and ` src/a.js` become two parts). zsh's
   `>!` keeps a target, but it's read as a file named `!`.
2. **`~`.** `emit` (`:74-79`) passes `~/x` as a relative name; `:159` makes it `$PWD/~/x`, so a home-folder
   write is judged as a file in the repository (wrong block), and `normpath` cancels `~` against a
   following `..`, so `~/../../<repo>/src/a.js` normalises to a path outside the repository (let through).
3. **A folder judged as a file.** `:134` emits an existing folder (`docs`); `edit_allowed docs` doesn't match
   `^docs/` (`lib.sh:24`), so it counts as code.
4. **The root.** `.` (or the root written out) normalises to `$ROOT`, which fails `"$ROOT"/*` at `:161`,
   so it's skipped as "outside". Also, without a `cd`, `:134` checks a `git checkout` operand only if a file
   or folder of that name exists, so globs (`src/*.js`) and deleted tracked files are never checked.
5. **Folders replacing work items (item 6).** `:119` judges only the last operand of `cp`/`mv`, never joined
   with the source's name, and never `mv`'s sources (which it removes). A destination folder such as
   `docs/work/F-1` is exempt, and the `work.md` refusal (`:163`) only matches the file's own path. `cp -t`
   names the destination first. `rm -rf` and `git checkout` of an item folder are judged as the exempt
   folder.
6. **Case and globs (item 7).** `:163` and `emit`'s `work.md | */work.md` are case-sensitive. Targets are
   parsed with `set -f` (`:89`) and never expanded, so `work.m*` is judged as a file literally named that,
   in an exempt folder.
7. **Spellings of the repository path (item 8).** `:159-161` compare text. When `$PWD` or `OOMM_ROOT` uses a
   symlinked spelling and `ROOT` came from git (physical), or the reverse, every relative target looks
   outside the repository; the same for a typed `/tmp/…` path, another letter case on APFS, and symlinks
   inside the repository (`docs/link -> ../src`).

## Approach
One idea throughout: judge the file the shell will really write; where the guard can't know, judge the
widest thing it could be (the folder, "any file", or refuse when it could be a `work.md`).

1. **Redirects (item 1).** Before the split at `:88`, rewrite in `scan` (quoted text is already masked):
   `>|` and `>!` → `>`; `>>|` and `>>!` → `>>`; `>&` followed (after optional spaces) by anything but a
   digit or `-` → `> `. `>&2`, `2>&1`, `>&-` and `&>` are unchanged.
2. **`~` (item 2).** In `emit`, a target starting with `~`:
   - `~` or `~/…` → `$HOME/…`, judged as an absolute path. Also `$HOME`, `${HOME}` and their `/…` forms
     (**Assumption:** worth doing here; it's the same wrong block).
   - If `HOME` is unset, empty or not absolute, or the command could change it (the raw command contains
     `HOME` other than as `$HOME` or `${HOME}`, as in `HOME=$R/src; echo x > ~/a.js` or `export HOME=…`),
     → `__ANY__`.
   - `~+` / `~+/…` → `$PWD/…` with no `cd`; `__ANY_CD__` after one (as today).
   - `~-…`, `~user…` and anything else → `__ANY__`, or `__ANY_CD__` after a `cd`. **Assumption:** `~user`
     isn't worth resolving (it would need `eval` or a directory lookup).
   - A `cd` doesn't change `HOME`, so `~/…` is judged the same way after one.
3. **Resolve before comparing (item 8).** New helper `physpath` in `lib.sh` (shared with the edit guard if
   open question 1 is yes). Input: the absolute path as written (relative ones joined to `$PWD`, not
   normalised first, because the kernel resolves `..` after symlinks).
   - Find the longest leading part that exists as a folder (`[ -d ]`), take its physical path with
     `(CDPATH= cd -P -- "$dir" && pwd -P)`, and append the rest, normalised.
   - If the whole path is a symlink (`[ -L ]`), follow it with `readlink` (up to 8 levels; a relative link
     is joined to its folder) and judge **both** the link and where it points: `>` and `cp` write through
     a link; `rm`, `mv` and GNU `sed -i` replace the link itself.
   - **Inside the repository** means the resolved path, or one of its parent folders, is the same folder as
     the root: a textual check against the root's physical path first (computed once), then
     `[ "$parent" -ef "$ROOT" ]` up the path. `-ef` compares device and inode, so `/tmp` and
     `/private/tmp`, any symlinked parent, and a different letter case on APFS all count; on a
     case-sensitive file system another case is another folder, as it should be. `rel` is the rest of the
     path.
   - The root itself, or a folder that contains it (`[ "$ancestor_of_root" -ef "$path" ]`), is "the
     repository folder" (step 4).
4. **Folders (items 3, 4 and 6).** A target that is the repository folder, a folder containing it, or an
   existing folder inside it is judged by what it holds:
   - **A folder holding work items:** the root (or one containing it), `docs`, `docs/work` or
     `docs/work/<x>` (any letter case) when a `work.md` exists under it (the `_templates` copy counts, as it
     does today).
     - `git checkout` / `git restore`: refused if it would change a `work.md`: `git diff --name-only
       [<source>] -- <folder>` lists one (source = the commit named before `--` in `checkout`, or
       `-s`/`--source` in `restore`; none = the index). So `git checkout -- docs` is allowed while the
       records are committed, and refused while an `oomm.sh approve` or `reset` is uncommitted (it would
       undo the engine's record).
     - Anything else (`rm -r`, `mv`, contents copied into it, `touch`, a redirect): refused in every
       phase, like a `work.md`. There is no `oomm.sh` command to delete an item; the message says so and
       asks the user (open question 5).
   - **Then** the folder is judged as any file inside it: the repository folder (or one containing it) as
     `__any_code_file__`; a git-ignored folder (`check-ignore <rel>/`) is allowed; otherwise
     `edit_allowed "<rel>/<name>"` with a placeholder name, so `docs` is exempt, `src` is code, and `tests`
     matches the test tier's path rule.
   - A path that doesn't exist is judged as a file, as today.
   - **`git checkout` / `git restore` operands** (`:125-135`), with or without a `cd`: after `--`, every
     operand is a path; before it, only `checkout`'s first operand can be a branch or commit (it names one
     with `rev-parse --verify` and no file or folder has that name, as `:131` does today), and the values
     of `-b`/`-B`/`--orphan`/`-s`/`--source` are skipped. Every other operand is a path whether or not it
     exists. Operands git reads as patterns (quoted text the guard masked, glob characters, `:` magic such
     as `:/`) are judged as the repository folder. After a `cd`, relative operands stay "any file", as
     today.
   - **`cp`, `mv`, `install`, `ln`** (`:119`): the destination is the `-t`/`--target-directory` value if
     given, else the last operand; every other non-option operand is a source (an option's value read as a
     source only adds a target). Unless `-T` is given, when the destination is an existing folder, ends in
     `/`, comes from `-t`, or there are several sources, the targets are `<destination>/<name of each
     source>`. A source ending in `/` or `/.`, `.` itself, or one the guard can't read copies its
     *contents*, so the destination folder itself is a target too (BSD `cp -R src/ dst` copies contents).
     Otherwise the target is the destination. `mv`'s sources are targets too (they're removed).
5. **Globs and case (item 7).**
   - The `work.md` refusal matches any letter case (`grep -Eiq`), here and in `emit` after a `cd`. On a
     case-sensitive file system a `WORK.md` is a different file; refusing it is a harmless wrong block.
   - A target with an unquoted `*`, `?`, `[` or brace list (`{a,b}`, not `${`) is judged as written, as
     today (its literal folder decides code or docs, and `*` doesn't cross `/`), **and** by the existing
     paths it can match: expanded with the guard's bash from the starting folder, `nocaseglob` and
     `nullglob` on, braces read as `*` (over-approximation). Each match goes through cheap checks (a
     `work.md` name, a folder holding work items, a symlink in any part after the literal prefix); a match
     that hits one is judged in full. Only existing files can be matched, so this is exact for the
     refusals.
   - `**` (zsh: any depth; bash 3.2 reads it as `*`): the literal folder before the first glob part is also
     judged as a folder target (step 4), so `docs/**/work.md` is refused and `src/**/*.js` is code.
   - After a `cd`, a relative target can't be expanded: it is `__WORKMD_CD__` when its last part, in lower
     case with braces as `*`, matches `work.md` as a pattern (`WORK.md`, `w*`, `work.m?`, `*`), otherwise
     `__ANY_CD__` as today (open question 3).
6. **Order in the main loop:** markers as today → resolve (step 3) → outside the repository: allowed (temp
   files, the home folder) → `work.md` in any case: refused → the repository folder or an existing folder:
   step 4 → git-ignored: allowed → `edit_allowed <rel>`.
7. **Messages.** New reasons, each naming the path: "holds work items' records; this command would
   replace or remove them" (with how to change an item); "restoring it would undo uncommitted changes to
   <work.md>: commit them first, or name the files you mean"; "the repository folder itself counts as
   code".

### Alternatives considered
| Option | Why not |
|--------|---------|
| Item 1: add `\|` to the redirect pattern only | The split at `:88` happens first; the pattern never sees `>\|` |
| Item 2: every `~` target is "any file" | Simpler, but keeps the wrong block on home-folder writes (`~/.config`, `~/Downloads`), the common case |
| Item 2: let bash expand the tilde (`eval`) | Running text from the command being judged |
| Items 3/4: every folder target is "any code file" | `git checkout -- docs` stays blocked (item 3 not fixed) |
| Items 3/6: refuse `git checkout`/`restore` of any folder holding work items | Same: `git checkout -- docs` stays blocked whenever `docs` is named, though it changes no record while they're committed |
| Item 6: judge a `cp`/`mv` destination folder by its contents | `cp notes.md docs/` would be refused (`docs` holds work items); joining the source's name is what the shell does |
| Item 7: refuse any glob under `docs/work/` | Wrong blocks on `docs/work/F-1/req*.md`; expanding is exact, since a glob can only match files that exist |
| Item 8: compare against both the physical and the logical spellings of the root | Covers only spellings the guard knows (`CLAUDE_PROJECT_DIR`, `$PWD`, `OOMM_ROOT`), not other symlinks, letter case, or symlinks inside the repository |
| Item 8: lower-case both paths | Wrong on case-sensitive file systems; `-ef` asks the file system |

## Decisions (ADRs)
n/a: the rule "judge what the shell writes, or the widest thing it could be" is the existing guard's rule
(`docs/work/2026-12-09-guard-cd-paths/plan.md`); nothing here is hard to reverse.

## Interfaces and contracts
n/a: the hook's input and exit codes are unchanged; only block messages are added.

## Data and migrations
n/a.

## Security and privacy
This closes ways past the guard (items 1, 2, 4, 6, 7, 8 and the extra forms) and two wrong blocks (items 2
and 3). The git pre-commit hook and the PR check are unchanged and remain the backstop for hand approvals
and tier changes.

### Threat model
| Asset / entry point | Threat (STRIDE) | Mitigation |
|---------------------|-----------------|------------|
| Code while approvals are missing, via a shell command | Elevation: a write the guard misreads (`>\|`, `>&f`, `~/..`, `.`, a symlinked or other-case path, a glob, a deleted file restored, `mv` out) | Steps 1–5; e2e cases for each |
| A work item's records (`work.md`), in every phase | Tampering: replaced through a folder (`cp`, `cp -R`, `mv`, `git checkout`), removed (`rm -rf`, `mv` away), or reached through case, a glob or a symlink | Steps 3–5; the pre-commit hook still refuses hand approvals |
| An approval or reset not yet committed | Repudiation: undone by `git checkout -- docs` or `.` | Step 4's `git diff` check |

**Residual (recorded in the known issue):**
- A symlink or folder created earlier in the same command (`ln -s $R /tmp/l && echo x > /tmp/l/src/a.js`):
  the guard sees the file system before the command runs. Same class as item 5.
- Folder forms after a `cd` (`cd docs/work && rm -rf I-1`): relative, so "any file"; allowed once code may
  change (open question 4).
- `git apply`, `patch` and `git stash pop` can change a `work.md` once code may change (unchanged).
- zsh glob syntax beyond `* ? [ ] { }` and `**` (qualifiers, `EXTENDED_GLOB`): `(` and `)` already split
  the word, so `work.md(.)` and `(#i)WORK.md` are still seen.

## Observability
n/a: the block message is the only output.

## Performance and reliability
- The fast path (`:63`) is unchanged: read-only commands cost the same (about 64 ms per call here today; a
  `docs/` write about 137 ms, measured over 10 runs on the fixture).
- Per target: one subshell for `cd -P`/`pwd -P` (10 cost 5 ms under bash 3.2 here) and builtin `-ef` /
  `-L` tests up the path. Glob expansion only for targets with glob characters; matches get string tests
  only, unless one hits a refusal. `git diff` only for `git checkout`/`restore` of a folder holding work
  items.
- Target: a single-target write costs no more than 20 ms more than on `main` (QA measures it).

## Rollout and rollback
Ships in the next release; projects get it with `oomm.sh upgrade`. No settings, data or migration.
Rollback: revert the commit.

## Cost
n/a.

## Risks
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| New wrong blocks: `git checkout -- docs` or `.` while an `oomm.sh` record is uncommitted; `rm -rf docs/work/<id>`; `cp -R x/ .` (contents into the root) in every phase; `touch` on an item folder | Low | A retry | Message says what to commit or to name files |
| After a `cd`, `rm -rf *` or `w*` refused in every phase (open question 3) | Low | A retry | Message asks for an absolute path, which is expanded and judged exactly |
| `mv` sources now judged: `mv src/a.js /tmp/` blocked while code may not change | Low | Correct block | — |
| Bash 3.2: no `${x,,}`, `globstar` or `readlink -f` | — | — | Use `tr`/`lower`, the `**` prefix rule and a `readlink` loop; `-ef`, `cd -P`, `pwd -P`, `nocaseglob`, `nullglob` exist in 3.2 |
| GNU/BSD: `cp -t`/`-T` are GNU only; BSD and GNU differ on `cp -R src/` | — | — | Both forms handled; the contents case is judged as the folder in both |
| A huge glob (`rm -rf node_modules/*`) slows the hook | Low | Seconds once | Matches get string tests only; QA times a 1,000-file glob |
| The hook's `HOME` differs from the shell's | Low | Wrong judgement of `~` | **Assumption:** both come from the same session; a command that sets `HOME` makes `~` "any file" |

## Tests (`tests/e2e.sh`)
"now" = fails on `main` today (proves the fix); "kept" = passes before and after (guards against a
regression). Without a work item (code blocked), unless marked *implement* (after `e2e.sh:178`, F-1 at
implement).

- **Item 1:** now 2: `echo x >| src/a.js`, `echo x >|src/a.js`, `echo x >>| src/a.js`, `echo x >& src/a.js`,
  `echo x >&src/a.js`; *implement* now 2: `echo x >! docs/work/F-1/work.md`, `echo x >| docs/work/F-1/work.md`.
  Kept 0: `ls >&2`, `ls 2>&1 >/dev/null`, `exec 3>&-`.
- **Item 2** (`HOME=$W/home`, so `~/../repo` is `$R`): now 0: `echo x > ~/notes.txt`, `cp /tmp/x ~/n.txt`,
  `echo x > $HOME/notes.txt`; now 2: `echo x > ~/../repo/src/a.js`; *implement* now 2:
  `echo x >> ~/../repo/docs/work/F-1/work.md`. Kept 2: `HOME=$R; echo x > ~/src/a.js`,
  `echo x > ~nobody/x`, `echo x > ~+/src/a.js`, `cd ~ && echo x > notes.txt` (`e2e.sh:134`).
- **Item 3:** now 0: `git checkout -- docs`, `git restore docs`; kept 2: `git checkout -- src`; kept 0:
  `git checkout -- docs/sub`.
- **Item 4:** now 2: `git checkout -- .`, `git checkout .`, `git restore .`, `rm -rf $R`,
  `git checkout -- src/*.js`, `git checkout -- nothere.js`; kept 0: `git checkout main`,
  `git checkout -b feat`.
- **Item 6** (*implement*): now 2: `cp /tmp/x/work.md docs/work/F-1/`, `mv /tmp/x/work.md docs/work/F-1`,
  `cp -R /tmp/x/ docs/work/F-1`, `cp -t docs/work/F-1 /tmp/x/work.md`, `rm -rf docs/work/F-1`,
  `mv docs/work/F-1 /tmp/`, `git checkout -- docs/work/F-1` and `git checkout -- docs` while F-1's
  `work.md` has uncommitted changes; without an item, now 2: `mv src/a.js /tmp/`. Kept 0 at implement:
  `cp /tmp/x/notes.md docs/work/F-1/`, `cp /tmp/x/a.md docs/`, `git checkout -- docs` once committed.
- **Item 7** (*implement*): now 2: `echo x >> docs/work/F-1/WORK.md`, `echo x >> docs/work/F-1/work.m*`,
  `sed -i '' 's/a/b/' docs/work/F-1/w*`, `sed -i '' 's/a/b/' docs/work/F-1/{work,x}.md`,
  `echo x >> docs/**/work.md`, `cd docs/work/F-1 && echo x >> WORK.md`, `cd docs/work/F-1 && echo x >> w*`.
  Kept 0: `sed -i '' 's/a/b/' docs/work/F-1/req*.md`, `echo x >> docs/work/F-1/notes.m*` (no match).
- **Item 8** (`ln -s "$R" "$W/rlink"`; `ln -s ../src docs/link` in the fixture): now 2:
  `echo x > $W/rlink/src/a.js`, `echo x > docs/link/a.js`; run from `$W/rlink` with
  `CLAUDE_PROJECT_DIR=$W/rlink`: `echo x > src/a.js`; run from `$R` with `OOMM_ROOT=$W/rlink`:
  `echo x > src/a.js`; *implement* now 2: `echo x >> $W/rlink/docs/work/F-1/work.md`. Only where the file
  system is case-insensitive (`[ "$R" -ef "<R in upper case>" ]`): now 2: `echo x > <R in upper case>/src/a.js`.
  Kept 0: `echo x > /tmp/oomm-scratch.txt` (`e2e.sh:84`), `echo x > $W/rlink/docs/n.md`.
- **Edit guard** (if open question 1 is yes): now 2: `$W/rlink/src/a.js`, `docs/link/a.js`, and an
  approval line written to `docs/work/F-1/WORK.md`.
- All existing guard cases pass unchanged, under bash 5 and `OOMM_TEST_BASH=/bin/bash`, on macOS and Linux.
- **QA:** run every command in `requirement.md` and the previous item's review probes against `main` and
  this branch; the only commands `main` blocks and this branch allows are the intended ones (home-folder
  writes, `docs` folder restores, `tests` folders for a test item, `~/…` after a `cd`).

## Knowledge base impact
| Page (docs/…) | Create / update | What changes | Done |
|---------------|-----------------|--------------|------|
| `known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md` | update | Items 1–4 and 6–8 fixed by this item; stays `open` for item 5 plus the residuals above; title reworded to what's left; `work_item:` set | |
| `architecture/flows/edit-guard-and-pr-check.md` | update | Rows 4–5: redirect forms, `~`, folders and the root, `cp`/`mv` naming, globs and case, resolving the path; line references | |
| `architecture/data-model.md` | update | Protected fields row: `work.md` refused in any case, through folders and globs; line references | |
| `CHANGELOG.md` | update | Unreleased: a Fixed entry; drop "symlinked spellings are a known issue" from the `cd` entry | |
| `quality/test-strategy.md` | update | e2e count from this item's QA | |
| `template/.oomm/hooks/guard-bash.sh` header comment | update | The forms it recognises | |

## Follow-ups (out of scope)
- Item 5 and the residuals above stay in the known issue.
- `git rm`, `git clean`, `git reset --hard`, `git mv` aren't parsed by the guard (they can remove code or
  an item folder). Worth a known-issue entry.
- If open question 1 is no: a known issue for the edit guard's case and symlink gaps.

## Open questions
| # | Question | Answer |
|---|----------|--------|
| 1 | Fix the edit guard's identical gaps (symlinked or other-case path, `WORK.md`) here with the shared `physpath`? Recommended: yes. | Yes, same item (Hem, 2026-12-10) |
| 2 | Fix the extra forms the reproduction found (`>&file`, zsh `>>\|`/`>!`/`>>!`, `cp -t`, `cp -R src/`, `mv` sources, item folders removed, `git checkout` of globs and deleted files, the logical/physical root, symlinks inside the repository)? Recommended: yes, they're in the same lines. | Include them (Hem, 2026-12-10) |
| 3 | After a `cd`, refuse in every phase a relative target whose last part could match `work.md` (`w*`, `*`, `WORK.md`)? It also refuses `cd build && rm -rf *`; an absolute path avoids it. Recommended: yes. | Refuse it (Hem, 2026-12-10) |
| 4 | Folder forms after a `cd` (`cd docs/work && rm -rf F-1`): keep them as "any file" (allowed once code may change) and record them in the known issue, or refuse every relative recursive target after a `cd` in every phase? Recommended: record them. | Record them in the known issue (recommended default; confirmed with the plan approval) |
| 5 | Removing a work item folder (`rm -rf docs/work/<id>`, `mv` it away) is refused in every phase, and there is no `oomm.sh` command for it, so the person removes it. Acceptable? Recommended: yes. | Yes, refuse (Hem, 2026-12-10) |

## Approval
Recorded by `oomm.sh approve`, not here: who and when in `work.md`, their words in `log.md`.
