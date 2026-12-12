---
id: 2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-
title: Shell guard misses links made by other programs in the same command
severity: low
status: open              # open | workaround | fixed | wont-fix
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8
work_item: docs/work/2026-12-10-guard-rest/
sources: template/.oomm/hooks/guard-bash.sh
---

# Known issue: Shell guard misses links made by other programs in the same command

## What happens
The list began as eight items on `main` (v1.2.8). `docs/work/2026-12-10-guard-gaps/`,
`docs/work/2026-12-10-guard-rest/` and `docs/work/2026-12-12-guard-runtime/` fixed or now refuse every
numbered item and the issues split off from it (lists below). What's left:

- **Links made by other programs.** A write through a symlink made in the same command by `tar`, `unzip`,
  `rsync`, `git clone`, a script, or `cp -R`/`-a` of a folder holding links. The guard looks at the file
  system before the command runs, so it judges the path as it is before the link exists. Links made by `ln`
  in the same command are handled.
- **Hard links made before the command** by other means: a write to one is judged by its own path, not by
  the file it shares.
- **Relative folder names after a `cd`** (item 10) other than `.`, `..`, `docs`, `work` or an item id count
  as "could be any file": refused while code may not change, allowed once it may.
- **Programs and interpreters** aren't parsed, by design: a pipe into a shell (`… | sh`), a script file
  (`bash x.sh`, `bash -s < x.sh`), `python -c`, `node -e` and the like (Q5 of
  `docs/work/2026-12-12-guard-runtime/`). Shell `-c` strings and heredocs fed to a shell are read.
- **Other programs that run a command** (`chronic`, `ionice`, `flock`, `caffeinate`, `watch`, `parallel`)
  aren't read as wrappers: the command after them is not judged.
- **A run-time value that climbs back with `..`** after an absolute folder outside the repository
  (`echo x > "/tmp/$f"` with `f=../<repository>/…` set outside the command): such a name is taken to stay in
  that folder and is allowed (Q1 (a) of `docs/work/2026-12-12-guard-runtime/`).
- **The output of file-listing commands** (`sed -i … $(grep -rl old src)`, `git ls-files '*.js' | xargs
  sed -i ''`) isn't read: it is a name made when the command runs, refused in every phase when it could be a
  `work.md`. Use a glob or `find … -exec`, which the guard judges by what they match (Q3 (a); reading it is
  `docs/improvements/2026-12-12-shell-guard-read-the-output-of-file-listing-comman.md`).
- **`rsync`** isn't read as a write: its destination isn't judged, also as `find … -exec rsync … {}`.
- **Functions from the shell profile**: the guard only sees the command, so a name on its allow-list of
  commands that can't set variables could be a function the user's profile defines (RVM's `cd`, lazy `npm`
  or `node` loaders, zsh `chpwd` hooks run by `cd`). Such a function could change a variable the guard
  thinks it knows. A profile lives outside the repository, so the guard doesn't stop an edit to one.

### Fixed or refused by docs/work/2026-12-12-guard-runtime/
20. **A redirect inside `"$(…)"`**: command substitutions, quoted or not, are read as commands.
21. **`<<` inside arithmetic, quotes, a here-string or a comment** no longer hides the lines after it.
22. **`find -delete`, `-exec`, `-ok` and `-fprint`** are judged by the files `find` could match.
23. **`git stash` push** is judged by the files it rewrites (and, with `-u`/`-a`, removes).
24. **Shell `-c` strings and heredocs fed to a shell** are read as commands; one the guard can't read
    (`bash -c "$CMD"`, `$'…'` with escapes, more than three nested shells) is refused in every phase.
25. **Targets made when the command runs.** Values the guard can know are worked out (a variable set once
    in the command where it is surely set, for the uses after it, in `$(…)` and `bash -c` strings too,
    `$TMPDIR`, `$PWD`, `$(pwd)`, `$(mktemp)`, values without `/`, `for` loops over plain
    words or globs, one word at a time; a value counts only while every command before the use is on an
    allow-list of commands that can't set shell variables, so an array element, a nameref, `${f:=…}`, a
    `trap`, a function or an alias can't change it unseen; a `trap` action is read as commands); any other, and a `~` or `$HOME` the guard can't place, is judged by
    its last part: refused in every phase when it could be a
    `work.md` or a folder holding work items, otherwise code.
26. **`xargs`, `nohup` and wrappers with options** (`nice -n 5`, `timeout 5`, `sudo -u x`, `env -i`,
    `command -p`, `time -p`, `stdbuf -oL`, `exec -a`, bundles such as `env -iu X` or `sudo -nu root`, and long options with a value such as `sudo --user
    root` or `timeout --signal KILL 5`), also named by a path (`/usr/bin/env`, `/usr/bin/xargs`) or spelled
    `\nohup`, no longer hide the command after them. `env -S'…'`, `-iS` and `--split-string` strings are read.
27. **Over 1,000 paths** (a big patch, a stash, a `find`): exempt paths and untracked ignored ones no longer
    count as code.

### Fixed or refused by docs/work/2026-12-10-guard-rest/
5. **A `cd` the guard can't see.** Every `eval` is refused in every phase. So is a command name made when
   the command runs (`$EDITOR file`, `$(which python3) x.py`, `${1}d docs`, `$'\x63d' docs`); write the
   name out instead. A shell function, an alias, `source` or `.` counts as a `cd`.
9. **A symlink or folder made earlier in the same command.** A write at or under a place a link made by
   `ln` in the same command lands is refused in every phase. A hard link's sources are judged too, and a
   destination that doesn't exist yet is also judged as `<destination>/<name of the source>`.
10. **Folder forms after a `cd`.** Removing, moving or copying a relative `.`, `..`, `docs`, `work` or an
    existing item id after a `cd` is refused in every phase.
11. **Commands that change files without naming them.** `git rm`, `git mv`, `git clean` (no paths: the
    untracked files), `git reset --hard`/`--merge`/`--keep` (no paths: the changed files), `git stash
    pop`/`apply` (the stash's paths), `patch`, `git apply` and `git am` (the paths in the patch) are
    judged by the files they touch, also after git's global options (`git -C`, `-c`, `--no-pager`). A patch
    the guard can't read (from a pipe or `-`) is refused in every phase; save it to a file first.
12. **zsh glob syntax.** Groups, `^`, `#`, `~` and `<n-m>` are read as `*` and judged by what they match. A
    group the guard can't read is refused in every phase.
13. **`--pathspec-from-file`.** Judged as the whole repository folder: code, and refused while a `work.md`
    has uncommitted changes.
14. **A tracked file that matches an ignore rule** isn't treated as ignored.
16. **Letters the file system folds.** `work.md` and `docs` spelled with U+212A (KELVIN SIGN) or U+017F
    (LONG S) are recognised before the file exists, in the shell guard and the edit guard.
17. **A raw U+0001 byte** anywhere in a command is refused in every phase.
18. **`..` or `/` inside a brace list past the 64-word budget** is refused in every phase.
19. **Redirect words** (`2>/dev/null`, `>&2`) after `sed -i`, `cp`, `install` and the other parsed commands
    aren't read as file operands.

Also fixed there: writer commands spelled another way (`\rm`, `/bin/rm`, `s''ed`).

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
On a branch with an item at implement: `tar -xf links.tar && echo x > link/work.md`, where the archive holds
a symlink `link` to `docs/work/F-1`: allowed.

## Workaround
None needed for normal use; AGENTS.md forbids working around the guard.

## Cause (if known)
The guard parses the command text and looks at the file system before the command runs; it doesn't run
the shell or the programs it calls.
