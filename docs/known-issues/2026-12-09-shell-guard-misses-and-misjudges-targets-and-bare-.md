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
The list began as eight items on `main` (v1.2.8). `docs/work/2026-12-10-guard-gaps/` and
`docs/work/2026-12-10-guard-rest/` fixed or now refuse every numbered item (lists below). What's left:

- **Links made by other programs.** A write through a symlink made in the same command by `tar`, `unzip`,
  `rsync`, `git clone`, a script, or `cp -R`/`-a` of a folder holding links. The guard looks at the file
  system before the command runs, so it judges the path as it is before the link exists. Links made by `ln`
  in the same command are handled.
- **Hard links made before the command** by other means: a write to one is judged by its own path, not by
  the file it shares.
- **Relative folder names after a `cd`** (item 10) other than `.`, `..`, `docs`, `work` or an item id count
  as "could be any file": refused while code may not change, allowed once it may.
- **Programs and interpreters** aren't parsed, by design. Separate known issues cover some of the cases:
  `2026-12-11-shell-guard-a-target-made-when-the-command-runs.md`,
  `2026-12-11-shell-guard-bash-c-and-sh-c-strings-are-not-read.md`,
  `2026-12-11-shell-guard-find-delete-and-find-exec-rm-are-not-p.md`,
  `2026-12-11-shell-guard-git-stash-push-is-not-checked.md`.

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
