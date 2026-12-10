# Plan: Shell guard: remaining gaps (git rm/clean/reset/mv, pathspec-from-file, tracked ignored files, Kelvin, U+0001, braces, sed redirects)

Revision 1, 2026-12-10. Scope (Hem, `work.md`): fix items 11, 13, 14, 16, 17, 18 and 19; refuse the forms the
guard can't see (5, 9, 12) in every phase; item 10 as decided unless this plan argues otherwise. Row numbers
(5.2, 11.20, …) and the findings G1–G7 refer to `requirement.md`. Choices for the owner are in *Questions*
at the end.

## Context
- `template/.oomm/hooks/guard-bash.sh`: a raw U+0001 byte becomes a space and "any file" (`:21-24`, `:304`);
  heredoc bodies are dropped and quoted text masked (`:30-69`); plain variables are substituted (`:73-77`);
  fast exit when nothing can write (`:80`); clobber and `>&file` redirects rewritten (`:84`); `HOME` worked out
  (`:97-102`); `emit` (`:103-130`) turns relative targets after a `cd` into `__ANY_CD__` or `__WORKMD_CD__`;
  `is_rev` (`:134-139`), `may_be_folder` (`:142-146`).
- `list_targets` (`:147-302`): a `cd` anywhere is found in the text (`:151-153`); the command is split at
  `; & | ( )` (`:154`) and each part read as words (`:156`), wrappers skipped (`:158`), the verb taken as the
  first word (`:159`). Targets: redirects (`:162`), `sed`/`perl -i` (`:164-183`), `tee`/`touch`/`truncate`/`rm`
  (`:184`), `cp`/`mv`/`install`/`ln` (`:185-247`), `patch` (`:248`), `git apply`/`am`/`stash` (`:251-252`),
  `git checkout`/`restore` (`:253-295`).
- Judging: caches and `prime_paths` (`:314-344`, which asks `git check-ignore` about `rel` and `rel/`, `:330`),
  `ignored` (`:345-350`), `holds_items` (`:364-376`), `workmd_fs` (`:379-383`), `judge_folder` (`:385-416`;
  `g:` kinds compare with a source at `:389-404`, any other kind refuses a folder holding items at
  `:405-407`), `judge` (`:419-449`), brace lists (`expand_braces` `:453-467`, budget `:473`, `judge_glob`
  `:474-494`, `glob_matches` `:498-527`), the main loop (`:538-557`).
- `template/.oomm/lib.sh`: `lower` (`:57`), `edit_allowed` (`:448-501`), `physpath` (`:508-528`), `in_root`
  (`:535-544`), `is_workmd` (`:555-558`). `template/.oomm/hooks/guard-edit.sh` resolves the path (`:25`,
  `:58`) and checks only `is_workmd` (`:30`).
- The header (`guard-bash.sh:10-11`) and the flow page say "anything it can't parse is allowed: it's a guard
  rail". This item changes that for named shapes that hide a `cd` or a write from the guard's own parser;
  programs, scripts and interpreters it doesn't parse stay allowed.

## Root cause (proven)
Each reproduced on 2026-12-10 against `template/` at 62bce13 under `/bin/bash` 3.2 (`requirement.md`).
- **5.** A `cd` is found only as the word `cd`, `pushd` or `popd` in the text (`:151-153`). `eval`'s argument is
  quoted text, masked as `'_Q_'` (`:39-44`), so neither a `cd` nor a write in it is seen (5.2–5.4). A command
  name made when the command runs is never recognised: `$(…)` and backticks are cut at `:154`, and the verb
  is compared literally at `:163` (5.6–5.11). A function, alias or sourced file runs in the current shell and
  can change folder, with nothing in the text to say so (5.12–5.14).
- **9.** `judge` resolves each target against the file system before the command runs (`:421`,
  `lib.sh:508-528`), and nothing records a link made earlier in the same command (9.1–9.4, 9.8). `ln`'s
  sources are never judged (only `mv`'s, `:239`), so a hard link to a repository file is made from outside
  and written later (9.5–9.7). A destination that doesn't exist is judged as a file unless it ends in `/`
  (`:230-236`), so `cp x docs/work/N8` after `mkdir docs/work/N8` is judged as a file `N8` (9.9).
- **10.** After a `cd`, a relative target is `__ANY_CD__` unless its name could be a `work.md` (`:123-127`);
  folder names aren't considered (decided 2026-12-10).
- **11.** `patch`, `git apply`/`am` and `git stash pop`/`apply` emit `__ANY__` (`:248`, `:251-252`), judged as
  `__any_code_file__` (`:542-545`) whatever they change: allowed once code may change, a `work.md` included
  (11.20, 11.24), and a docs-only patch is blocked while code is (11.22). `git rm`, `mv`, `clean` and `reset`
  have no case (`:250-296`) and don't pass the fast path (`:80` lists `apply|am|checkout|restore|stash`).
- **12.** The split at `:154` cuts a zsh group glued to a path (`docs/work/(F-1)/` → `docs/work/`). Only `* ? [`
  and braces are glob characters (`:143`, `:556`); `#`, `^`, `~` (EXTENDED_GLOB) and `<n-m>` aren't, and the
  redirect pattern (`:162`) stops at `<` and `>`, so `F-<->/work.md` is read as `F-` (12.2–12.9).
- **13.** `--pathspec-from-file=…` is skipped as an option (`:277`), leaving no path; the separate-value form
  reads the file name as a path (13.1).
- **14.** `ignored` (`:349`) and `prime_paths` (`:330`) also ask about `"$rel/"`. `git check-ignore` leaves out
  tracked paths, but `src/keep.log/` isn't in the index, so `*.log` matches it: `git check-ignore -q --
  src/keep.log` exits 1, `… src/keep.log/` exits 0 (git 2.54). The folder query (`:414`) is right: `dist/`
  holding a tracked file exits 1.
- **16.** `is_workmd` (`lib.sh:555-558`) knows ASCII letter case only. Other spellings are caught only when
  the path exists (`workmd_fs`, `holds_items` use `-ef`; `pwd -P` gives the on-disk spelling, so `cd -P
  doc<ſ>/wor<K>; pwd -P` prints `…/docs/work`). A new name keeps its spelling. APFS folds U+212A to `k` and
  U+017F to `s` (no other code point in the ranges searched). The edit guard checks only `is_workmd`
  (`guard-edit.sh:30`), so even an existing `work.md` spelled with `<K>` takes a hand phase change (16.6).
- **17.** `:21-24` turns the byte into a space and adds `__ANY__` (`:304`): "any file", never "could be a
  `work.md`" (17.1); and a byte anywhere, a heredoc included, blocks where code is blocked (17.2).
- **18.** An unexpanded list is judged as written and as `*` (`:502-507`); `*` doesn't cross `/` and drops
  `..`, so `tests/{../src/a.js,x}` is judged as `tests/*` (18.1, 18.2).
- **19.** `set -- $part` (`:156`) keeps redirect words as operands; `:162` collects their targets separately,
  but the verb loops (`:164-247`, `:253-295`) read them as operands, and for `cp`/`install`/`ln`/`mv` the last
  one is the destination (`:217`), so the real destination is never judged (19.1–19.6).
- **G1.** The fast path needs the verb after a space or separator (`:80`) and `:163` compares the bare word:
  `\rm`, `/bin/rm`, `s''ed` aren't normalised (the `cd` check is, `:151-152`). **G5.** `:250` reads the first
  word after `git` as the subcommand, so `git -C . checkout …` is never parsed.

## Approach
Two rules, both from the owner's scope: where a bit more parsing shows the real target, judge it (no new
refusal); where the shape hides a `cd` or a write from the parser itself, refuse it in every phase with a
message that says how to write it so it can be judged. Commands that run programs (scripts, interpreters,
`make`) stay allowed, as today.

### Shared changes
- **S1. Command words** (items 5, G1, G5). A new awk pass reads the command with heredoc bodies dropped but
  quotes kept (the output of the first awk at `:30-35`, saved before masking). It tracks quotes, `$(…)`,
  `$((…))`, backticks and `( )`, and prints the first word of each simple command: at the start, after `;`,
  `&`, `|`, a newline, `(`, `{`, `$(`, a backtick, and after the keywords, wrappers and `NAME=value`
  assignments that `:158` skips (plus `exec`). Quoted text inside the word is kept, so `$(printf c)d` and
  `"$(git rev-parse --show-toplevel)"/scripts/x.sh` are one word each. Each word is normalised: backslashes
  and empty quotes dropped, quotes around plain text dropped, a path reduced to its last part (`/bin/rm` →
  `rm`). A word whose last part still holds `$`, a backtick or quoted non-plain text is **made at run time**.
  The per-part verb (`:159`) uses the normalised name (G1), and the fast path (`:80`) runs its pattern on the
  normalised text with an optional path before the verb, and doesn't exit when a command word is `eval` or
  made at run time.
- **S2. Operands without redirect words** (item 19, and the patch input for item 11). After `:156`, the words
  are rebuilt without redirects: a word starting with an optional descriptor number and `>`, `>>`, `<`, `<<`,
  `<<<`, `>&`, `<&` or `&>` is dropped, and when the operator stands alone the next word goes with it. A `<
  file` input is remembered for `patch`/`git apply`/`git am`. Redirect targets are still collected by `:162`.
- **S3. `fold`** (item 16), new in `lib.sh` next to `lower`: lower case, then U+212A → `k` and U+017F → `s`
  (`${t//$'\342\204\252'/k}`, `${t//$'\305\277'/s}`; `$'\nnn'` exists in bash 3.2).

### Item 5
- **5a. `eval`** as a command word (also `\eval`, `e''val`, `builtin eval`, `command eval`): refused in every
  phase (message M1).
- **5b. A command word made at run time** (S1): refused in every phase (M2). Not refused: a word whose
  expansion is followed by a plain last part (`$HOME/bin/tool`, `"$VIRTUAL_ENV"/bin/python`,
  `"$(git rev-parse --show-toplevel)"/scripts/x.sh`): that runs a program by its path, in a child process that
  can't change the shell's folder, like `./scripts/x.sh` today; if the last part is one of the guard's verbs
  (`$(dirname "$(command -v sed)")/sed -i …`) it is parsed as that verb.
- **5c. Functions, aliases and sourced files: counted as a `cd`** (recommended in Q1; the owner's decision
  says refuse). `after_cd` (`:148-153`) is also set when a command word is `source` or `.`, or a name the
  guard can't place: no `/`, not a keyword or builtin of the hook's bash (`type -t`), not a program on the
  hook's `PATH` (`type -P`), and not one of zsh's builtins that don't change folder (`print setopt unsetopt
  autoload whence where which rehash noglob emulate zmodload typeset functions bindkey compdef zstyle`). Then,
  exactly as after a visible `cd`, relative targets count as "any file" and a name that could be a `work.md`
  is refused in every phase (5.12–5.15). **Assumption:** the hook's `PATH` is the shell's; a program found
  only on the shell's `PATH` counts as a possible `cd`, which only blocks relative writes after it while code
  is blocked. If Q1 is "refuse": such a word **and** a relative target in the same command → refused in every
  phase (M3).

### Item 9
- **9a. Links made in the command.** `list_targets` also emits where each link lands, with kind `L`: `ln` in
  any form; `cp` with `-s`, `-l`, `--symbolic-link` or `--link`; and `mv`, or `cp` with `-R`, `-r`, `-a`, `-P` or
  `-d`, of a source that is a symlink (`[ -L ]`). The place is what the `cp`/`mv`/`ln` parser already emits
  (the destination, or `<folder>/<name>`). In the main loop, any other target at or under a link place (both
  resolved with `physpath`, compared at a `/` boundary after `fold`) is refused in every phase (M4). A link
  place the guard can't read (masked text, made at run time, a glob) refuses every other target of the
  command except `/dev/…` (M4). After a `cd`, a relative link place is left to the after-`cd` rules.
- **9b. Hard links** (`ln` without `-s`/`--symbolic`, `cp -l`/`--link`): the sources are targets too, judged
  as writes, since writing either name changes the file now or later (9.5–9.8). Not a refusal shape: a
  hard link to a `work.md` is refused like any write to it, one to code is judged as code.
- **9c. A destination that doesn't exist yet** (no trailing `/`, one source, no `-T`) is judged as written and
  also as `<destination>/<name of the source>`, since an earlier command may have made it a folder (9.9).
- **Residual** (recorded in the known issue): a folder holding symlinks copied with `cp -R`/`-a`, links made
  by other programs (`tar`, `unzip`, `rsync`, `git clone`, scripts) in the same command, and hard links made
  before the command by other means.

### Item 10: recommendation
Change it, narrowly (Q3). After a `cd`, a relative target that a command removes, moves or replaces as a
folder (`rm -r`/`-R`/`--recursive`/`-d`, `rmdir`, `mv` sources and destination, `cp -R` and `ln` destinations,
`git rm -r`, `git mv`, `git clean` paths) is refused in every phase when its last part, after `fold` and with
braces as `*`, is `.` or `..`, or matches (as a pattern) `docs`, `work` or the id of an existing work item
(`$ROOT_PHYS/docs/work/*/work.md`, listed once per call) (M5). Every other relative target stays "any file".
Why: 5c makes the residue reachable without typing `cd` (`z docs/work && rm -rf F-1`, `source x && …`), and
this rule only costs commands that name `.`, `..`, `docs`, `work` or an item id after a `cd` (10.2–10.6).

### Item 11
- **11a. git's global options** (G5, needed for the rest): `-C <dir>`, `-c <k=v>`, `--git-dir`,
  `--work-tree`, `--namespace` (with `=` or a separate value), `--no-pager`, `-p`, `--paginate`, `--bare`,
  `--literal-pathspecs`, `--glob-pathspecs`, `--noglob-pathspecs`, `--icase-pathspecs`,
  `--no-optional-locks` are skipped to find the subcommand. With `-C <dir>` relative operands are joined to
  `<dir>`; with `--git-dir`, `--work-tree`, or a `GIT_DIR=`/`GIT_WORK_TREE=` assignment, the git command's
  operands are judged as after a `cd`. The fast path matches `git` followed anywhere by one of the
  subcommands below (over-matching only costs a full parse).
- **11b. `git rm`**: `--cached`, `-n`/`--dry-run` write no file (no targets); `-r`, `-f`, `-q`,
  `--ignore-unmatch`, `--sparse`, `--pathspec-file-nul`, `--` skipped; `--pathspec-from-file` as item 13.
  Operands are paths, read like `checkout`/`restore` operands (`:285-290`: a pattern is the repository
  folder; after a `cd`, "any file"). A folder holding work items is refused (`:405-407`); a `work.md` too.
- **11c. `git mv`**: the operands go through the `cp`/`mv` branch as `mv` (sources and destination, into a
  folder, the `n` mark for folders landing in `docs/work`); `-n`/`--dry-run` writes nothing; `-f`, `-k`, `-v`
  skipped.
- **11d. `git clean`**: `-n`/`--dry-run` writes nothing. Otherwise the operands are paths, and with none, the
  repository folder (the owner's decision: code), judged with a new kind `c`. In `judge_folder`, a folder
  holding work items is then refused only if the clean could remove a `work.md`: `git ls-files -o -z --
  <folder>` (with `--exclude-standard` unless `-x` or `-X` is given) lists an untracked `work.md` under it
  (after `fold`) (M6). Otherwise judged as today: the repository folder counts as code, `docs` is exempt
  (11.10–11.14). This over-approximates `-e` and missing `-d`, and never runs `git clean` itself.
- **11e. `git reset`**: `--hard`, and `--merge`/`--keep` (Q7), are the repository folder with kind
  `g:<commit>` (default `HEAD`), so the existing restore check (`:389-404`: worktree and index compared with
  the commit) refuses it while it would undo an uncommitted or staged `work.md`; otherwise it counts as code
  (11.15–11.19). `--soft`, `--mixed`, `-N`, no mode, or paths write no file.
- **11f. `git apply`, `git am`, `patch`: the patch's own paths.**
  - Where the patch comes from: file operands (`git apply <file>…`, `git am <file>…`), `patch -i <file>` /
    `--input=`, `patch`'s second operand, a `< file` input (S2), or a heredoc body of the same command (the
    raw command holds it). Standard input from a pipe or `-`, a file that doesn't exist, or a name the guard
    can't read: refused in every phase (M7; Q4).
  - No file written: `git apply --check`, `--stat`, `--numstat`, `--summary` (without `--apply`), `--cached`;
    `patch --dry-run`.
  - Paths read with one `grep -E` over the header lines (`diff --git a/X b/Y`, `--- `, `+++ `, `rename
    from`/`to`, `copy to`; `/dev/null` skipped). `git apply`/`am`: strip `-p<n>` (default 1), prepend
    `--directory=<d>`, and judge each path both from the repository root and from the folder the command
    runs in (**Assumption:** git's rules for a patch applied from a subfolder aren't modelled; judging both
    covers them). `patch`: strip `-p<n>`/`--strip=<n>`; with no `-p`,
    every suffix of each path is judged (**Assumption:** POSIX uses the last part and GNU may use more, so
    all of them is the safe reading); `-d <dir>` prefixes; relative to the folder the command runs in. After
    a `cd`, as after a `cd`.
  - Each path is judged like a redirect target; they are primed in one batch (`prime_paths`). Over 1,000
    distinct paths, the patch counts as the repository folder (code) plus a `work.md` name check on every
    path, to bound the cost.
- **11g. `git stash pop|apply [<stash>]`**: paths from `git diff --name-only <stash>^1 <stash>` plus, when
  `<stash>^3` exists, `git ls-tree -r --name-only <stash>^3` (its untracked files); `<stash>` defaults to
  `stash@{0}`, a number `n` is `stash@{n}`. A stash git can't resolve gives no target (git fails as well).
  Judged like patch paths (11.24, 11.25). `git stash` push is G6 (Q6).

### Item 12
Readable zsh syntax is judged as a glob (over-approximated as `*`, so it can only add matches); only a group
the guard can't read is refused (Q8). Done on the masked text before the split (`:154`) and in `emit`:
- **12a. Groups.** A `(` glued to a preceding word character (not a space, `;&|<>()`, `$` or `=`), or right
  after a redirect operator, with an optional ksh prefix `@ * + ? !`, up to its matching `)` and any
  qualifier after it, becomes `*`. Not groups: `$(`, `$((`, `<(`, `>(`, `=(`, `\(`, and `name()` / `name ()`
  (a function definition); matching uses a stack, so `$(pwd)/docs/x.md` is untouched. So `docs/work/(F-1)/`
  is `docs/work/*/`, `w(o)rk.md` is `w*rk.md`, `@(work).md` is `*.md` (12.2, 12.4), and `work.md(.)` stays
  refused (12.1). A group holding a space, a `/` or another group, or one without its `)`, glued to a word, is
  refused in every phase (M8).
- **12b. EXTENDED_GLOB inside a target word:** `^` makes its path part `*`; `X#` and `X##` become `*` in place
  of `X` (`wor#k.md` → `wo*k.md`); `~` (not a leading tilde) drops the rest of the path part (`work.md~x` →
  `work.md`; an exclusion only narrows). A `#` starting a word is still a comment (12.5–12.7).
- **12c. Numeric ranges** `<n-m>` (digits optional) glued to a word character on either side become `*`
  before the redirect pattern runs: `F-<->/work.md` → `F-*/work.md` (12.8, 12.9). A `<` after a descriptor
  number (`0<file`, `3<&-`) stays a redirect.

### Item 13
`--pathspec-from-file=<f>` or `--pathspec-from-file <f>` (and git's unique prefixes) on `checkout`, `restore`
and `rm` adds the operand `:`, a pattern, judged as the repository folder (`:286`); the value is skipped. So
it is judged like `git restore .`: code while code is blocked, and refused while it would undo an
uncommitted `work.md` (13.1–13.3).

### Item 14
A path counts as git-ignored only if it isn't tracked. In `ignored` (`:345-350`) and `prime_paths` (`:326-334`),
paths that `git check-ignore` reports are checked with `git ls-files -z -- ":(literal)<path>"…` (one call per
batch, or per single path, and only for paths reported as ignored); a tracked one isn't ignored. The folder
query (`:414`) is unchanged (14.1–14.4).

### Item 16
`fold` (S3) replaces the letter-case-only comparisons in `is_workmd` (`lib.sh:555`, so both guards),
`holds_items` (`:366`), the `n` check (`:428`), `emit`'s after-`cd` name (`:124`) and `glob_matches`' name tests
(`:513-515`). The edit guard (Q9) then refuses a Write that creates `docs/work/N8/wor<K>.md` or
`docs/wor<K>/N9/work.md` (`guard-edit.sh:31`) and checks protected lines in an existing `work.md` spelled with
`<K>` (`:35-51`) (16.1–16.7). On a case-sensitive file system these are other files; refusing them is a
harmless wrong block, as for `WORK.md`.

### Item 17
`:21-24` and `:304` are replaced: a command holding a raw U+0001 byte is refused in every phase before
anything else (M9) (17.1, 17.2).

### Item 18
In `glob_matches` (`:502-507`), a brace word that wasn't expanded and has a list holding `/` or `..` is refused
in every phase (M10) (18.1–18.4), rather than "any file" as the known issue suggested (Q5: "any file" still
lets 18.2 write a `work.md` at implement).

### Item 19
S2 (19.1–19.6).

### Messages
Each is a reason line in the existing block message (`add`), except M9.
- **M1** "- eval: it runs text the guard can't read, which could change folder or write any file (a work.md
  too). Run the command itself, without eval."
- **M2** "- `<word>`: a command name made when the command runs; the guard can't tell what it runs (cd, sed -i,
  rm …). Write the command's name; a path to a program is fine."
- **M3** (only if Q1 is "refuse") "- `<word>`: may be a shell function, alias or sourced file that changes
  folder, and this command writes `<target>` after it. Write that path as an absolute path."
- **M4** "- `<target>`: written through a link this command makes (`<place>`); the guard checks paths before
  the command runs, so it can't tell where this lands. Make the link in one command and use it in the next
  (the guard then follows the link)."
- **M5** "- `<name>`, after a cd: it could be a work item's folder or one holding them, which the shell may
  not remove, move or replace. If it isn't one, write it as an absolute path."
- **M6** "- `<folder>`: git clean would remove `<work.md paths>` (work items' records not yet committed).
  Commit them first, or name the files to clean."
- **M7** "- `<command>`: reads a patch the guard can't see (standard input, or a file that isn't there yet),
  so it could change any file, a work.md too. Save the patch to a file and apply that file."
- **M8** "- `<word>`: zsh pattern syntax the guard can't read (a group holding a space, a / or another
  group). Name the files, or use * ? [ ] { }."
- **M9** "Blocked: this command holds a raw \001 control byte, which the guard can't read past. Write it as an
  escape (printf '\001') instead."
- **M10** "- `<word>`: a brace list the guard didn't expand (this command's lists make more than 64 words)
  holds / or .., so it could name any file, a work.md too. Split the command, or name the files."

### Refused in every phase: exact shapes and what they cost
| Shape (item) | Refused exactly when | Legitimate commands it blocks |
|--------------|----------------------|-------------------------------|
| `eval` (5a) | A command word is `eval`, in any spelling, after any wrapper | `eval "$(ssh-agent -s)"`, `eval "$(pyenv init -)"`, `eval "$(direnv export bash)"`, `eval "$(/opt/homebrew/bin/brew shellenv)"`, `eval $(minikube docker-env)`, `eval "$cmd"` in one-liners |
| Command name made at run time (5b) | A command word's last part holds `$`, a backtick or unreadable quoted text | `$EDITOR file`, `${PYTHON:-python3} x.py`, `$(which python3) x.py`, `$(command -v node) x.js`, `"$SHELL" -lc '…'`, `$CC -o a a.c`, `for t in lint test; do $t; done` |
| Function, alias, `source`, `.` (5c) | Not refused if Q1 is "count as a cd" (recommended); otherwise such a word plus a relative target | With Q1 "cd" (blocked only while code is blocked): `source .venv/bin/activate && python gen.py > docs/r.md`, `nvm use 20 && npm run docs > docs/api.md`, `ll > docs/listing.md`. With Q1 "refuse", the same in every phase |
| Write through a link made in the command (9a) | A target at or under a place a link lands in the same command, or any other target when that place can't be read | `ln -sf build-42 /tmp/current && cp out.txt /tmp/current/`, `ln -s ../shared/x.js src/x.js && echo y >> src/x.js`; the order doesn't matter (a write before the `ln` counts too) |
| Folder name after a `cd` (10, if Q3 is taken) | See *Item 10* | `cd site && rm -rf docs`, `cd pkg && rm -rf work`, `cd sub && rm -rf ..`, `cd x && mv . ../y`, a folder named like an item id |
| Patch the guard can't read (11f) | Input from a pipe, `-`, a file that doesn't exist, or an unreadable name | `git diff main -- src \| git apply`, `git format-patch -1 --stdout \| git am`, `curl -sL <url>.patch \| git apply`, `git apply -` |
| Unreadable zsh group (12a) | A glued `(…)` holding a space, `/` or another group, or unbalanced | `[[ $x =~ ^(a b)$ ]] && echo x > docs/n.md` (an unquoted regex with a space), names like `notes(draft 2).md` unquoted |
| Raw U+0001 (17) | The byte anywhere in the command | A heredoc or quoted text holding a raw `\001` (none in normal use) |
| Unexpanded brace list with `/` or `..` (18) | The command's lists make more than 64 words and such a list holds `/` or `..` | Generated commands with more than 64 brace words and a path inside a list |

Not refusals (judged instead): readable zsh syntax (12), hard links (9b), folders made earlier (9c),
`--pathspec-from-file` (13), `git clean` and `git reset --hard` (11), patch and stash paths (11).

### Alternatives considered
| Option | Why not |
|--------|---------|
| 5c: refuse functions, aliases and `source` outright, as the decision says | Blocks `source .venv/bin/activate && …` in every phase; counting them as a `cd` gives the same protection as a visible `cd` (Q1) |
| 5b: refuse any expansion in a command word | Also blocks `$HOME/bin/tool` and `"$(git rev-parse --show-toplevel)"/scripts/x.sh`, which run a program by path, as `./scripts/x.sh` does today |
| 5a: read `eval`'s literal argument as part of the command | More parsing for a rare form; the common `eval "$(…)"` stays unreadable either way (Q2) |
| 9: refuse any command that makes a link and writes anything else | Blocks `ln -s … && npm test > /tmp/out`; the place comparison is exact for what the parser sees |
| 9: follow the new link (map the target back to its source) | Right only for links the guard parses; `cp -R` of a plain folder would map writes to the copy back to the original (a wrong block) |
| 11d: run `git clean -n` with the parsed options | Exact, but runs git with options taken from the command; `ls-files -o` over-approximates safely and costs the same |
| 11f: keep patches as "any file" | A `work.md` changes at implement through any patch (11.20) |
| 12: refuse any word holding zsh syntax | Blocks `rm docs/x.md~` and names with `#` or `^`; reading them as `*` is exact for refusals, since a glob only matches files that exist (Q8) |
| 13: read the pathspec file | More code for a rare option; judging it as the repository folder is what `git restore .` gets |
| 14: drop the `rel/` query | `git check-ignore build` doesn't match a `build/` rule when `build` doesn't exist yet; keeping it and checking "tracked" handles both |
| 18: "any file" (the known issue's proposal) | 18.2 writes a `work.md` at implement (Q5) |

## Decisions (ADRs)
n/a: refusing named shapes the guard can't read is a narrow change to one hook's rule, recorded in its header
comment, the flow page and the CHANGELOG, and undone by reverting the commit.

## Interfaces and contracts
The hook's input and exit codes are unchanged; block messages are added (M1–M10). `lib.sh` gains `fold`,
used by both guards. No configuration.

## Data and migrations
n/a.

## Security and privacy
Closes ways past the guard in every phase (5, 9, 11, 12, 16, 17, 18, 19; G1 and G5 if taken) and removes
wrong blocks (11.22, 19.1–19.3). New git calls take only paths and parsed options from the command, always
after `--` where git allows it (`ls-files`, `diff`, `ls-tree`); the guard never runs `git clean`, `apply` or
`patch`, never `eval`s command text (standards §3), and reads a patch file only with `grep`.

### Threat model
| Asset / entry point | Threat (STRIDE) | Mitigation |
|---------------------|-----------------|------------|
| A `work.md`, in every phase | Tampering: through `eval`, a command name made at run time, a function `cd`, a link or hard link made in the command, a zsh group or range, a fold spelling (shell and Edit tool), a U+0001 byte, an unexpanded `..` list, a redirect hiding `cp`'s destination, `git rm`/`mv`/`clean`, a patch, a stash | 5a–5c, 9a–9c, 12, 16, 17, 18, 19, 11; e2e cases for each |
| Code while approvals are missing | Elevation: `git rm`/`mv`/`clean`/`reset --hard`, `git -C`, `\rm`, `/bin/rm`, a tracked file under an ignore rule, a link made in the command | 11, G1, G5, 14, 9 |
| An approval or reset not yet committed | Repudiation: undone by `git reset --hard`, `--pathspec-from-file`, `git clean` of a new item | 11e, 13, 11d |
| The hook itself | Denial of service: a huge patch, stash or untracked tree pushes the hook past 30 s (a timed-out hook doesn't block) | Caps and batching (*Performance*), QA timings |

**Residual** (into the known issue): links made by other programs or by `cp -R` of a folder holding links;
hard links made before the command; G2–G4, G6, G7 if not taken (Q6); item 10 if kept (Q3); programs and
interpreters, which the guard doesn't parse by design.

## Observability
n/a: the block message is the only output.

## Performance and reliability
Today, on the fixture (mean of 10 hook calls): `ls -la src` 64 ms, `echo x > docs/n.md` 90 ms, `echo x >
src/a.js` 192 ms, `git checkout main` 96 ms, `rm -rf dist` 156 ms, `sed -i '' … docs/x.md` 88 ms.
- **Fast path.** S1 is one extra awk process (a few ms), run only when the cheap text test can't exit: the
  normalised write pattern matches, or the text holds `$`, a backtick or `eval`. Read-only commands without
  those cost the same as today.
- **Per target.** S2, S3, 12, 16, 17, 18 are string operations. 5c: `type -t`/`type -P` (builtins) per command
  word, only when the command has a relative target. 9a: `[ -L ]` per `cp`/`mv` source and string
  comparisons. 10: one glob of `docs/work/*/work.md` per call, only after a `cd`. 14: one `git ls-files` only
  for paths `check-ignore` calls ignored. 11: `git rm`/`mv` as `cp`/`mv` today; `reset --hard` two `git diff`
  calls (as `checkout` today); `clean` one `git ls-files -o` (grows with untracked files); a patch one `grep`
  over its file plus one `prime_paths` batch, capped at 1,000 paths; a stash two or three git calls.
- **Targets** (QA measures): read-only commands within 5 ms of today; a single-target write within 20 ms of
  today; worst cases under 5 s each, far below the 30 s limit: a 5,000-file patch, `git clean -fd` with
  10,000 untracked files, `git stash pop` of a 5,000-file stash, and the existing ten 64-word brace lists.
- **Reliability.** A git call that fails (no `HEAD`, an unresolvable stash) gives no target where git itself
  would fail, and "the repository folder" where the guard can't tell.

## Rollout and rollback
Ships in the next release; projects get it with `oomm.sh upgrade`. No settings, data or migration. The
CHANGELOG lists the new refusals and what to write instead (*Refused in every phase*). Rollback: revert the
commit(s).

## Cost
n/a.

## Risks
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| New refusals block legitimate commands (`eval "$(…)"`, `$EDITOR`, a patch from a pipe) | Medium | A retry | Each message says what to write instead; the cost list is in the CHANGELOG |
| 5c: a program on the shell's `PATH` but not the hook's counts as a possible `cd` | Low | Relative writes after it blocked while code is blocked | **Assumption** above; an absolute path works; QA runs the common tools (`npm`, `pytest`, `make`, `node`) |
| The parser grows (S1, 12a): a word or paren mis-split hides or invents a target | Medium | A missed or wrong block | Test-first cases per shape; all 391 e2e cases unchanged; QA runs the previous item's probes against `main` and the branch |
| `git ls-files -o` slow on a huge untracked tree | Low | Hook timeout, which doesn't block | QA times 10,000 untracked files; ignored files skipped unless `-x` |
| zsh and bash read some syntax differently (`<->`, `@( )`) | Low | Over-approximation only | Read as `*`, never narrower |
| Bash 3.2, BSD tools | — | — | No `${x,,}`, `mapfile` or `readlink -f`; `$'\nnn'`, `type -P`, `[ -L ]`, `-ef` exist in 3.2; BSD `cp` has no `-s`/`-l` (the forms then never occur) |
| G7 while implementing: the installed edit hook reads `+++ b/docs/work/…` in an edit to `tests/e2e.sh` as a target | High | The implementer is blocked | Build patch text at run time in the tests (*Tests*) |

## Tests (`tests/e2e.sh`, written first)
"now" fails today and proves the fix; "kept" passes before and after. Same helpers as today (`gbash`, `gh`,
`gedit`, `t`). Sections: no work item (code blocked, before `e2e.sh:196`); F-1 at implement (after `:328`);
test tier Q-1 (after `:364`).
- **Fixture.** In the first commit (`e2e.sh:7`): `.gitignore` also gets `*.log` and `build/`, and `src/keep.log`
  and `build/keep.js` are committed with `git add -f` (not `dist/`: `e2e.sh:57` expects `rm -rf dist` to be
  allowed). Run the suite once after this change, before adding cases, to show no existing case moves.
  Patches are written to `$W` at run time with the path in a variable (`p=docs/work/F-1/work.md; printf
  'diff --git a/%s b/%s\n--- a/%s\n+++ b/%s\n@@ -1 +1 @@\n-x\n+y\n' "$p" "$p" "$p" "$p"`), because a literal
  `+++ b/docs/work/…` line in an edit is read as a target by the installed edit hook (G7). The function name
  for 5c is `oomm_nofn` (on no `PATH`). Fold cases run only where the file system folds (an existing path
  tested in another spelling, as `e2e.sh:376` does), and are counted when skipped.
- **No work item.** 5: now 2: 5.2, 5.3, 5.6–5.10, `oomm_nofn docs && echo x > ../src/a.js`, `. ./env.sh &&
  echo x > ../src/a.js`, `eval "$(ssh-agent -s)"` (message contains "without eval"), `$EDITOR docs/n.md`;
  kept 0: `oomm_nofn docs`, 5.17–5.19; kept 2: 5.1, 5.5. G1 (if taken): now 2: `\sed -i '' s/a/b/ src/a.js`,
  `/usr/bin/sed …`, `s''ed …`, `\rm src/a.js`, `/bin/rm src/a.js`, `/bin/cp /tmp/x src/a.js`. G5 (if taken):
  now 2: `git -C . checkout -- src`, `git -c core.x=y restore src`, `git --no-pager checkout -- src`. 9: now 2:
  9.1–9.3, 9.5, 9.6 (links under `$W`); kept 0: 9.10–9.12. 11: now 2: `git rm src/a.js`, `git mv src/a.js
  src/b.js`, `git clean -fd`, `git clean -f src`, `git reset --hard`, `git reset --hard HEAD~1`, `git reset
  --merge HEAD~1` (Q7); now 0: `git apply $W/docs.patch`, `patch -p1 < $W/docs.patch`; kept 0: `git rm
  --cached src/a.js`, `git rm -n src/a.js`, `git mv docs/a.md docs/b.md`, `git clean -n`, `git clean -fd
  docs`, `git reset --soft HEAD~1`, `git reset HEAD~1`. 13: now 2: both 13.1 forms. 14: now 2: `echo x >
  src/keep.log`, `echo x > build/keep.js`; kept 0: `echo x > src/new.log`, `echo x > build/new.js`, `rm -rf
  build/new`; kept 2: `rm -rf build`. 16 (folding file systems): now 2: 16.1 (main), 16.2; edit guard now 2:
  Writes to both paths of 16.5. 17: kept 2: the existing `\001` case, now with M9's text. 19: now 0: 19.1–19.3;
  kept 2: 19.4.
- **F-1 at implement.** 5: now 2: 5.4, 5.11, `oomm_nofn docs/work/F-1 && echo x >> work.md`; kept 0: `.
  ./env.sh && echo y > ../src/a.js`. G1: now 2: `\sed -i '' s/a/b/ docs/work/F-1/work.md`, `\rm -rf
  docs/work/F-1`, `/bin/rm -rf docs/work/F-1`. 9: now 2: 9.4, 9.7, 9.8, 9.9. 10 (if Q3 is taken): now 2:
  10.2–10.5; kept 0: 10.6. 11: now 2: 11.4, 11.8, 11.20, 11.23 (Q4); with an untracked `docs/work/N1/work.md`:
  `git clean -fd`, `git clean -fd docs`; with an uncommitted change to F-1's `work.md`: `git reset --hard`;
  with a stash changing F-1's `work.md`: `git stash pop`, `git stash apply stash@{0}`; kept 0: 11.5, 11.9,
  `git apply $W/src.patch`, `git clean -fd` with nothing untracked, 11.19, `git reset --hard` once the
  records are committed. 12: now 2: 12.2, 12.4–12.9; kept 2: 12.1, 12.3, 12.10; kept 0: `echo x >>
  docs/work/F-1/notes.md~`, `echo $(date) >> docs/work/F-1/notes.md`. 13: now 2: 13.3; kept 2: 13.4. 16: now
  2: 16.1, 16.3; edit guard now 2: 16.6; kept 2: 16.4, 16.7. 17: now 2: 17.1, 17.2. 18: now 2: 18.2; kept 2:
  18.3. 19: now 2: 19.5, 19.6.
- **Test tier.** 18: now 2: 18.1; kept 0: 18.4.
- **Timing.** A 2,000-file patch, and `git clean -fd` with 2,000 untracked files, each judged in under 5 s.
- All existing cases pass unchanged under bash 5 and `OOMM_TEST_BASH=/bin/bash`, on macOS and Linux.
- **QA:** every row of `requirement.md` against `main` and this branch; the previous item's probes; the
  only commands `main` allows and this branch refuses are the ones in *Refused in every phase* (plus those
  that are now judged correctly); timings against the table above.

## Knowledge base impact
| Page (docs/…) | Create / update | What changes | Done |
|---------------|-----------------|--------------|------|
| `known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md` | update | Items 5, 9–14, 16–19 fixed or refused (saying which shapes are refused); the residuals above stay; title reworded to what's left; `status` `fixed` only if nothing remains; `work_item:` set | |
| `known-issues/` (new entries) | create | One per finding of G2–G7 the owner leaves out (Q6); G7 is about `run.sh`, not this guard | |
| `architecture/flows/edit-guard-and-pr-check.md` | update | Row 3 (edit guard: `fold`); rows 4–5 (command words, refused shapes, git's global options and `rm`/`mv`/`clean`/`reset`, patch and stash paths, zsh syntax, links, redirect words, tracked ignored files, `fold`); *Failure handling* row "Input or command can't be parsed: allowed" gains "except the shapes it refuses"; line references | |
| `architecture/data-model.md` | update | *Protected fields* row (`:109`): `fold` (U+212A, U+017F) in both guards; `work.md` through patches, stashes, `git rm`/`clean`/`reset`, links; line references | |
| `quality/test-strategy.md` | update | e2e count from this item's QA, and the skipped fold cases | |
| `CHANGELOG.md` | update | Unreleased: a Fixed entry; the new refusals and what to write instead; drop "A `cd` hidden in `eval`, a backtick or a function is still a known issue" (`:77-78`) | |
| `template/.oomm/hooks/guard-bash.sh` header (`:2-11`) | update | The forms it recognises, and the shapes it refuses instead of allowing | |

## Follow-ups (out of scope)
- The findings of G2–G7 not taken (Q6), as known issues.
- GNU `cp --parents` (copies to `<folder>/<source path>`) isn't parsed.
- `docs/improvements/2026-12-10-shell-guard-cost-of-many-plain-targets-is-unbounde.md` stays open: patch and
  stash paths are batched here, plain targets still aren't.

## Questions
**Answered by Hem Singh on 2026-12-10:** every recommendation accepted ("Accept all"): Q1 (a), Q2 (a), Q3 (b),
Q4 (a), Q5 (a), Q6: take G1 and G5, record G2, G3, G4, G6 and G7 as known issues, Q7 (a), Q8 (a), Q9 (a).

| # | Question | Options | Recommendation |
|---|----------|---------|----------------|
| Q1 | Item 5: a shell function, alias, `source` or `.` can change folder unseen. The decision says refuse; counting them as a `cd` closes the same rows (5.12–5.15). | (a) Count them as a `cd`: relative targets "any file", `work.md`-like names refused in every phase. (b) Refuse in every phase when the command also has a relative target (M3): `source .venv/bin/activate && python gen.py > docs/r.md` refused even at implement. (c) Refuse every command using one, in every phase. | (a): same protection as a visible `cd`, cost only while code is blocked. |
| Q2 | Item 5: how to treat `eval`? | (a) Refuse every `eval` (5a). (b) Read a literal argument (`eval 'cd docs'`) as part of the command and refuse only others; `eval "$(…)"`, the common form, is refused either way. | (a): simpler, same practical cost. |
| Q3 | Item 10: change the 2026-12-10 decision? | (a) Keep: folder forms after a `cd` allowed once code may change; Q1 (a) makes them reachable without a `cd` (`z docs/work && rm -rf F-1`). (b) Refuse in every phase a relative folder removal, move or copy after a `cd` whose last part is `.`, `..`, `docs`, `work` or an existing item id (M5). (c) Refuse every relative folder removal or move after a `cd` (blocks `cd frontend && rm -rf dist`). | (b): closes the residue for a few rare names. |
| Q4 | Item 11: a patch the guard can't read (pipe, `-`). | (a) Refuse in every phase (M7). (b) Keep "any file": blocked while code is, allowed at implement, a `work.md` included. | (a): it is the only way 11.23 can't change a `work.md`; saving the patch to a file is a one-step retry. |
| Q5 | Item 18: an unexpanded brace list holding `/` or `..`. | (a) Refuse in every phase (M10). (b) "Any file", as the known issue proposed. | (a): (b) lets 18.2 write a `work.md` at implement; only commands with more than 64 brace words are affected. |
| Q6 | Findings G1–G7 (`requirement.md`): take any here? | Per finding: take, or record as a known issue. | Take **G1** (writer commands spelled `\rm`, `/bin/rm`, `s''ed`: every phase, a `work.md` included; S1 does it) and **G5** (git's global options: item 11 would be hidden without it). Record **G2** (a target made at run time; refusing it would block `> "$tmp"` and `> "$(mktemp)"`), **G3** (`bash -c`, like any interpreter), **G4** (`find -delete`; judging its start folders would refuse `find . -name '*.pyc' -delete` in every phase), **G6** (`git stash` push; recoverable from the stash) and **G7** (the edit hook, a separate fix). |
| Q7 | Item 11: `git reset --merge` and `--keep` also write files. | (a) Judge them like `--hard`. (b) Only `--hard`, as the decision says. | (a): same effect on files, same rule. |
| Q8 | Item 12: the decision says refuse; readable zsh syntax can be judged exactly instead. | (a) Read groups, `^`, `#`, `~` and `<n-m>` as `*` and judge the matches; refuse only unreadable groups (M8). (b) Refuse any target word holding zsh syntax (also blocks `rm docs/x.md~`, names with `#` or `^`). | (a): closes every row with almost no wrong blocks. |
| Q9 | Item 16: also fix the edit guard (16.5–16.6: a Write can change `phase:` in a `work.md` spelled with `<K>`, in every phase). | (a) Yes, with the shared `fold`. (b) Shell guard only; record the edit guard as a known issue. | (a): it is a hand-approval path and the same one-line helper. |

## Approval
Recorded by `oomm.sh approve`, not here: who and when in `work.md`, their words in `log.md`.
