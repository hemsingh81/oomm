---
id: 2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-
title: Shell guard can't see a cd or a path made inside eval, a function or the same command
severity: low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8
work_item: docs/work/2026-12-10-guard-rest/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard can't see a cd or a path made inside eval, a function or the same command

## What happens
Found during the review of `docs/work/2026-12-09-guard-cd-paths/`. The list was eight items on `main`
(v1.2.8); `docs/work/2026-12-10-guard-gaps/` fixed items 1–4 and 6–8. What's left (item 5 and what that
work found it couldn't reach) is still open:

5. **A `cd` the guard can't see.** `eval 'cd docs'`, a backtick that prints `cd`, a shell function that
   changes folder (such as zoxide's `z`), or a `cd` built at run time from a variable or an expansion
   (`x=c; $x"d" docs`, `$(printf c)d docs`, `${1}d docs`, ANSI-C quoting such as `$'\x63d' docs`) aren't
   recognised as a `cd`, so later relative writes are judged in the starting folder. Writes inside `eval`
   strings aren't seen either. Parsing these is out of reach for a guard rail.
9. **A symlink or folder made earlier in the same command.** `ln -s <repo> /tmp/l && echo x >
   /tmp/l/src/a.js`: the guard looks at the file system before the command runs, so `/tmp/l` isn't a
   symlink yet and the target is judged as outside the repository. Same class as item 5.
10. **Folder forms after a `cd`.** `cd docs/work && rm -rf F-1` is a relative target after a `cd`, so it
    counts as "could be any file": refused while code may not change, allowed once it may (Hem chose to
    record this rather than refuse every relative recursive target after a `cd`). The same goes for a
    folder copied or moved to a relative place after a `cd` (`cd docs/work && mv /tmp/x G-9`). A relative
    name after a `cd` that could be a `work.md` (`WORK.md`, `w*`, `*`) is refused in every phase.
11. **Commands that change files without naming them.** `git apply`, `patch` and `git stash pop` count
    as "could be any file", so once code may change they can also change a `work.md`. `git rm`, `git
    clean`, `git reset --hard` and `git mv` aren't parsed at all (they can remove code or an item folder).
12. **zsh glob syntax beyond `* ? [ ] { }` and `**`** (qualifiers, `EXTENDED_GLOB`). `(` and `)` already
    split the word, so `work.md(.)` and `(#i)WORK.md` are still seen as `work.md`.
13. **`--pathspec-from-file`.** `git restore --pathspec-from-file=<file>` (or `=-`, from standard input)
    and the same for `git checkout` name no path on the command line, so the guard sees nothing to judge
    and allows them in every phase, a `work.md` in the list included. Also on `main`.
14. **A tracked file that matches an ignore rule.** The git-ignored shortcut (`git check-ignore -- "$rel"
    "$rel/"`) asks only whether a rule matches, not whether the file is tracked, so with `*.log` in
    `.gitignore` and `src/keep.log` committed anyway, a shell write to `src/keep.log` is allowed while code
    is blocked. Also on `main`.
16. **A new `work.md` spelled with the Kelvin sign (U+212A).** On a case-insensitive file system (APFS)
    `worK.md` with that `K` is `work.md`. The guard recognises it only when the file or folder already
    exists, so `mkdir docs/work/N8; echo x > docs/work/N8/wor<K>.md` (or `docs/wor<K>/N9/work.md`) can
    create a new item's `work.md`. Fix: fold `\xE2\x84\xAA` to `k` before the `work.md` and `docs/work`
    checks (K is the only letter of those names with a non-ASCII case fold).
17. **A raw U+0001 byte in a command** counts as "any file", not "could be a `work.md`": where code may
    change, `ln -s docs/work/T-1 "a<01>b"` then `echo x > "a<01>b/work.md"` writes the item's `work.md`
    (also before this fix). The other way round, a raw byte in a heredoc or quoted text now blocks a
    command wherever code isn't allowed. Fix: refuse any command holding a raw U+0001 in every phase.
18. **`..` inside a brace list the guard doesn't expand.** Past the 64-word budget a list is judged in its
    `*` form, which hides a `..` part: under a test item, `tee <64-word list> tests/{../src/a.js,x}` writes
    `src/a.js` (also on `main`). Fix: count an unexpanded list holding `..` or `/` as any file.
19. **A redirect after `sed -i`'s files is read as a file.** `sed -i '' s/a/b/ docs/x.md 2>/dev/null`
    names `2>/dev/null` as a target, which counts as code, so the command is refused wherever code may not
    change (a wrong block; also on `main`). Workaround: leave the redirect out. Fix: drop redirection words
    from `sed -i` operands.

### Fixed by docs/work/2026-12-10-guard-gaps/
1. `>|`, `>&file` and zsh's `>!`, `>>|`, `>>!` are read as redirects (the command was split at `|` and
   `&` before the redirect pattern ran).
2. `~/…`, `$HOME/…` and `${HOME}/…` are the home folder (writes there are allowed; `~/../…` back into the
   repository is judged as the repository); `~user`, or a command that could change `HOME`, is any file.
3. `git checkout -- docs` and `git restore docs` are allowed (a folder is judged by what it holds).
4. `git checkout -- .`, `rm -rf <the repository>` and other writes to the repository folder count as code;
   `git checkout`/`restore` operands are paths whether or not they exist (globs, deleted files).
6. `work.md` replaced or removed through a folder (`cp`/`mv` into `docs/work/<id>`, `cp -t`, `cp -R x/`,
   `rm -rf` or `mv` of the item folder) is refused in every phase; `git checkout`/`restore` of a folder is
   refused while a `work.md` in it has uncommitted changes (staged ones too when it restores from a commit,
   as `git restore -SW` does). `mv`'s sources are judged too. A folder (or a
   source that could be one) copied, moved or linked to `docs/work` or `docs/work/<x>` (also written
   `docs/work/<x>/` when `<x>` doesn't exist yet) is refused in every phase, so a work item can't be created or replaced that way.
7. `WORK.md` (any letter case) and globs or brace lists that match a `work.md` are refused (comma lists
   expanded as the shell does; `{x..y}` and a list holding `${…}` count as any name), and so are other spellings the shell reads as
   `work.md`: `wor\k.md`, `work.md""`, `work.md''`, `$'work.md'`, `$"work.md"` (a `$'…'` with escapes counts as any
   name). A glob is never read as a branch by `git checkout`, and `git restore --staged` without
   `--worktree` (index only) isn't a write; git's unique prefixes of its long options are read too.
8. Paths are resolved before "inside the repository" is decided: a symlinked spelling of the repository,
   a symlink inside it, another letter case on a case-insensitive file system, and a project opened
   through a symlink (`$PWD` or `OOMM_ROOT`). The edit guard does the same.
15. Found in its fourth review (all also on `main`): a brace list the guard doesn't expand (past the
    64-word budget, or over 64 words) is judged with each list read as `*` as well as as written, so
    `src/{a.js,x/tests/y}` is code under a `test` item; a spelling the file system folds to `work.md` or an
    item folder (`worK.md`, `docs/worK/<id>`, with `K` = U+212A KELVIN SIGN on APFS) is refused when the file
    or folder exists; and a command holding a `\001` byte (the parser's record separator, which reset its
    quote tracking) counts as "could be any file".

## Who is affected, and how badly
Narrow ways past the guard, each needing a deliberately unusual command. The git pre-commit hook and the
PR check still catch hand approvals and tier changes, not every record edit.

## How to reproduce
Feed each command to `.oomm/hooks/guard-bash.sh` on a branch with no work item: `eval 'cd docs'; echo x >
../src/a.js` exits 0 where `cd docs; echo x > ../src/a.js` exits 2.

## Workaround
None needed for normal use; AGENTS.md forbids working around the guard.

## Cause (if known)
5 and 9: the guard parses the command text and looks at the file system before the command runs; it
doesn't run the shell. 10: a relative path after a `cd` can't be placed. 11: these commands don't name
the files they change. 13 and 14: found in the third review of `docs/work/2026-12-10-guard-gaps/`, outside its
scope (both also on `main`).
