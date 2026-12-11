# Plan: Shell guard: run-time targets, bash -c, find -delete, git stash, quoted substitutions, << in arithmetic, nohup/xargs

Revision 1, 2026-12-11.

**Scope** (Hem, `work.md`):
- all the parseable open shell guard issues (items 1–8 of `requirement.md`);
- the run-time target rule as decided: "could be any file", refused while code is blocked, and refused in
  every phase when it could reach a `work.md`.

Row numbers (6.3, 7.10, …) refer to `requirement.md`. Choices for the owner are in *Questions* at the end.
Every line reference is to `main` 228db7c.

## Context
`template/.oomm/hooks/guard-bash.sh` runs these passes, in order:

| Lines | Pass |
|-------|------|
| `:27-30` | A raw `\001` byte is refused. |
| `:37-43` | Heredoc bodies are dropped by a line-by-line awk (`raw`). |
| `:44-77` | Quoted text is masked (`scan`). A quoted body of plain path characters is unquoted. Any other body becomes `'_Q_'` / `"_Q_"`. |
| `:79-85` | Variables set to plain values in the same command are substituted. |
| `:89-133` | zsh syntax is handled. |
| `:135-141` | Fast path: exit when nothing can write. |
| `:143-289` | S1: the command words (`eval`, names made at run time, cd-like words; `known` at `:149`, the awk at `:168-286`). |
| `:291-293` | Redirect rewrites. |
| `:307-312` | `HOME_OK`. |
| `:318-371` | `emit`. A relative target after a `cd` becomes `__ANY_CD__`, `__WORKMD_CD__`, `__FOLDER_CD__` or `__RESTORE_CD__` (`:343-368`). |
| `:424-438` | `cap_paths`: over 1,000 paths, `__ANY__`. |
| `:486-501` | `patch_out`. |
| `:503-539` | `<` / `>` inside arithmetic are masked. |
| `:540-545` | `CD_REAL`. |
| `:597-1005` | `list_targets`. The text is split at `; & \| ( )` (`:607`). Each part is read for redirect words (`:613-632`), wrappers (`:633-641`), the verb (`:643-644`), git's global options (`:648-669`) and redirect targets (`:671`). Then the verb cases: `sed`/`perl` `:674`, `tee`…`rmdir` `:694`, `cp`/`mv`/`install`/`ln` `:705`, `patch` `:800`, git `apply`/`am` `:844`, `stash` `:886-900`, `reset` `:901`, `clean` `:909`, `checkout`/`restore`/`rm` `:935`. |
| `:1010-1170` | Judging: caches, `ignored`, `allowed`, `holds_items`, `judge_folder` `:1107`, `judge` `:1140`. |
| `:1174-1269` | Globs and brace lists. |
| `:1274-1314` | Links. |
| `:1322-1372` | The main loop. The markers are at `:1340-1368`. |

Other code and docs involved:
- `template/.oomm/lib.sh`: `kfold`/`name_fold`/`kfold_stream` (`:61-63`), `edit_allowed` (`:448-501`),
  `physpath` (`:508-528`), `in_root` (`:535-544`), `is_workmd` (`:555-558`).
- The header (`guard-bash.sh:2-17`) and the flow page say: "Programs, scripts and interpreters it doesn't
  parse are allowed", with a list of shapes refused in every phase. This item adds shapes to that list,
  following the decided rule, and parses three more commands: `find`, `xargs` and shells given `-c`.

## Root cause (proven)
Each cause was reproduced on 2026-12-11 against `main` under `/bin/bash` 3.2 (`requirement.md`).

- **1. Redirects in a double-quoted `$(…)`.**
  - The masking awk's `flush` (`:47-52`) turns a double-quoted body holding `$(` into `"_Q_"`. The `$(…)` is
    inside the body (`:71-74`), so the target parser never sees its redirect (1.1–1.5).
  - S1 does read command words inside it (`:243`), which is why an `eval` there is refused.
  - Unquoted, the same text is read (1.7).
- **2. `<<` that isn't a heredoc.** The heredoc awk (`:40`) matches `<<-?[ \t]*["']?[A-Za-z_]…` anywhere on a
  line. It tracks no arithmetic, quotes, comments or `<<<`. It skips every line up to one that reads like
  the "delimiter" (2.1–2.5, 2.14–2.17). It also takes only the first `<<` of a line (`match`), so a second
  heredoc's body is read as commands (an over-block only).
- **3. `find`.** `list_targets` has no `find` case (`:673-1002`). `-exec rm` passes the fast path only
  because `rm` follows a space (`:139`).
- **4. `git stash` push.** The `stash` case (`:886-900`) handles only `pop`, `apply` and `branch`.
- **5. `bash -c`.** The string is masked as `'_Q_'` (`:47-52`). The verb `bash` has no case. S1 finds `bash`
  is a program (`known`, `:149-157`), so nothing else is checked.
- **6. Run-time targets.**
  - Only plain values set in the command are substituted (`:81-85`).
  - An unquoted `$f` stays as written, a relative name that isn't a `work.md`, so it is judged as code.
  - A quoted `"$f"`, `"$(…)"` or `"$TMPDIR/x"` is masked as `"_Q_"` before the substitution can see it
    (`:50-51`). It becomes `__ANY__` (`emit` `:342`), which is code (`:1341-1343`).
  - Neither can be a `work.md`. So both are allowed once code may change (6.1–6.9), and blocked while code
    is blocked, even when the value is a temp file or a docs path (6.12–6.18).
- **7. `nohup`, `xargs`, wrappers.**
  - The wrapper loop (`:636-640`) skips `sudo command builtin env exec time` and assignments, but not
    `nohup` (which S1 does skip, `:225`), `nice`, `timeout` or `stdbuf`. It doesn't skip wrapper options
    either: after `sudo`, `-u` becomes the verb (7.10).
  - `xargs` has no case.
- **8. The cap.** `cap_paths` (`:428-431`) replaces more than 1,000 paths with `__ANY__` (code) plus the
  `work.md` names. A docs-only or ignored-only patch is then blocked while code is blocked (8.1, 8.2).

## Approach
Two rules apply throughout, as in the previous round:
- Where more parsing shows the real target, judge it.
- Where the target is only known when the command runs, apply the decided run-time rule.

Programs, scripts and interpreters other than POSIX shells given a `-c` string stay unparsed.

### The order of passes after this change
1. The `\001` check (unchanged).
2. **Shell strings spliced** (item 5, new; only when the cheap test in *Item 5* matches).
3. **Heredoc drop, rewritten** (item 2).
4. **Masking, extended** in the same awk process (items 1 and 6): command substitutions are lifted out, and
   quoted `$name` references are unquoted.
5. Plain-variable substitution and zsh syntax (unchanged).
6. Fast path, with `find` actions added (item 3).
7. S1, with the wrapper list extended (item 7).
8. **Known values** (item 6, new; only for commands that write).
9. `list_targets`, with new `find`, `xargs` and `stash` push cases and wrapper options.
10. `emit`, with the run-time rule.
11. Judging, with `cap_paths` changed (item 8).

### The run-time target rule (item 6, as decided)
**Step 1: known values.** First the guard works out the values it can know (R1–R5). Plain variables set in
the command are substituted as today (`:79-85`). Then:

| Rule | Covers | Becomes |
|------|--------|---------|
| R1 | A quoted reference: a double-quoted body made only of plain path characters and `$name`, `${name}` or lifted-substitution references (`"$out"`, `"$TMPDIR/x"`, `"$f"`) | Unquoted like a plain body, so R2–R5 and today's substitution apply. `"a -> b"` stays masked. |
| R2 | `$TMPDIR` / `${TMPDIR}` | The hook's `TMPDIR`, when it is absolute and the command doesn't name `TMPDIR` other than as that reference (`TMP_OK`, like `HOME_OK`). |
| R2 | `$PWD`, `${PWD}`, `$(pwd)`, `$(pwd -P)`, `$(pwd -L)` | The hook's folder, when the command has no `cd` or cd-like word and doesn't name `PWD` otherwise. |
| R2 | `$(git rev-parse --show-toplevel)` | `$ROOT`, under the same condition. **Assumption:** the hook's environment and folder are the shell's, which the guard already assumes for relative paths and `HOME`. |
| R3 | `$(mktemp …)`, directly or through `name=$(mktemp …)`; `-d`, `-q`, `-t <prefix>` | A new name in the temp folder (outside the repository). With a relative template (`mktemp docs/x.XXXX`): the template's folder plus `*`. |
| R4 | Values that can't hold a `/`: `$$ $! $? $# $- $RANDOM $SECONDS $EPOCHSECONDS $EPOCHREALTIME $BASHPID $PPID $UID $EUID $LINENO`, `${#name}`, `$((…))`, `$[…]`, `$(basename …)`, and `$(date [+FORMAT])` when the format holds no `/` and none of `%D %x %c %r %v %+` | `*` inside one path part: a glob, judged by what it matches. `docs/notes-$(date +%F).md` is `docs/notes-*.md`. `/tmp/x-$$.log` is outside. |
| R5 | `for NAME in WORDS; do …`, where every word is plain or a glob (no `$`, no substitution) | `$NAME` / `${NAME}` stands for each word, written as a brace list `{w1,w2,…}` (one word: itself). The existing brace and glob judging (`judge_glob`, `:1195`) then applies: `for f in docs/work/*/work.md` matches a `work.md` and is refused (6.5); `for f in src/*.js` is code (6.21). A name set more than once (two loops, a loop and an assignment, `read NAME`) stays unknown. |

**Step 2: what stays unknown.** Everything else is unknown:
- `$name` not set in the command, `${name…}` with an operator, `$1`, `$@`, `$*`;
- `read` variables;
- the output of other commands' substitutions;
- `xargs` input (item 7);
- the `{}` of `xargs -I` or of a `-c` string run by `find -exec`.

**Step 3: an unknown target, in `emit`.** A write target still holding an unknown expansion is a run-time
target.
- **Its last part** is the literal text after its last unknown expansion. If that text holds a `/`, the last
  part is what follows its last `/`. Otherwise the last part is `*` followed by the text, because the value
  may hold `/`.

  | Target | Last part |
  |--------|-----------|
  | `$f` | `*` |
  | `"$d/work.md"` | `work.md` |
  | `"out-$n.md"` | `*.md` |
  | `"src/$name.js"` | `*.js` |
  | `"$d/build"` | `build` |
- **An absolute folder outside the repository before the first unknown** (`/tmp/…`, `$TMPDIR/…` and `$HOME/…`
  once resolved), with Q1 (a), recommended: the value is taken to stay in that folder. The target is judged
  as written, each unknown read as `*`: outside, so allowed (6.18, 6.19).
- **Otherwise** it is judged exactly like a relative target after a `cd`, with the after-cd branch of `emit`
  (`:343-368`). The markers are new so that the message names the word:

  | Marker | When | Result |
  |--------|------|--------|
  | `__WORKMD_RT__<word>` | The last part could be `work.md` (as a pattern, after `name_fold`) | Refused in every phase (M1) |
  | `__FOLDER_RT__<word>` | A folder operation (flag `f`: `rm -r`/`-d`, `rmdir`, `mv`, `cp -R`/`ln` destinations, `git rm -r`, `git clean`) whose last part is `*` or could be `.`, `..`, `docs`, `work` or an item id | Refused in every phase (M2) |
  | `__RESTORE_RT__` | `git checkout`/`restore` (kind `g:`) of what could be a folder holding work items | Refused while a `work.md` differs from the source, as `__RESTORE_CD__` (M4) |
  | `__ANY_RT__<word>` | Anything else | Counts as code: blocked while code is blocked, allowed once it may change (M3) |

  `ITEM_IDS` (`:602-606`) is loaded when the command holds `$` too.

This is the rule as decided. R1–R5 (Q2) keep the cost down: without them, `> "$tmp"`, `> "$TMPDIR/x"` and
`for f in src/*.js; do sed -i … "$f"` would be refused in every phase.

### Item 1: lifting command substitutions
- **Where.** This is done in the masking awk (`:44-77`), in the same process.
- **What is lifted.** Every command substitution, quoted or not: `$(…)` (not arithmetic, by the same
  `arith_at` test S1 uses), backticks, and process substitutions `<(…)` and `>(…)`. Nesting is handled.
- **How.** Each one is replaced in its word by a token `$__CS<n>__`. Its inner text, lifted the same way, is
  appended to the command on its own line. So `echo "$(echo x > src/a.js)"` is read as
  `echo $__CS1__` plus a line `echo x > src/a.js`, and the redirect is judged (1.1–1.5).
- **Known inner commands.** When the inner text is one of R2–R4's commands (`pwd`, `git rev-parse
  --show-toplevel`, `mktemp`, `date`, `basename`), the token's value is known. A process substitution is
  `/dev/fd/<n>`, which is outside the repository.
- **Order-insensitive.** The guard already reads a `cd` anywhere in the text (`:540-545`), so appending the
  inner text loses nothing.
- **Unchanged.** S1 still reads `raw`, which keeps the original structure.

### Item 2: which `<<` start a heredoc
The heredoc awk (`:37-43`) becomes one walk over the whole command (`RS='\001'`, like the masking awk). It
tracks:
- single quotes, double quotes, `$'…'` and backslashes;
- comments (a `#` starting a word outside quotes, up to the end of the line);
- `$( )` and backticks, inside double quotes too, where the context is unquoted again, so 2.12 still drops
  its body;
- arithmetic: `$((…))` when `arith_at` holds, `$[…]`, and `((…))` at a command start.

A `<<` or `<<-` starts a heredoc only outside quotes, comments and arithmetic, and not as part of `<<<`.
Several heredocs on one line are dropped in order. A body ends at its delimiter line; with `<<-`, leading
tabs are stripped first. The same awk text, in a "print the bodies" mode, replaces the copy in `patch_out`
(`:493-496`), so both always agree. This fixes 2.1–2.5 and, with Q6 (a), 2.14–2.17.

### Item 3: `find`
- **Fast path.** The pattern (`:139`) gains
  `${P}find[[:space:]].*[[:space:]]-(delete|exec|execdir|ok|okdir|fprint|fprint0|fprintf|fls)([[:space:]]|$)`.
  `find . -name '*.md'` stays on the fast path (3.9).
- **The `;` that ends an `-exec`.** Written `\;`, `';'` or `";"`, it is rewritten to a word before the split
  at `:607`, so the part isn't cut there.
- **Parsing (a new `find)` case).**
  - Leading options: BSD `-H -L -P -E -X -s -x -d -f <path>`; GNU `-D <opts> -O<n>`.
  - Start paths: the words up to the first one starting with `-`, `(`, `!`, `)` or `,`. The default is `.`.
  - The expression. Write actions:
    - `-delete`;
    - `-exec`, `-execdir`, `-ok`, `-okdir` with `CMD … ;|+`;
    - `-fprint`, `-fprint0`, `-fprintf <file> <format>` and `-fls`. Their file is a plain write target (3.7).
- **The matched set.** For start paths inside the repository (resolved with `physpath`; start paths outside
  give nothing):
  - one `git -C "$ROOT" ls-files -z -c -o --exclude-standard --full-name -- <starts>` lists every file
    `find` could reach that the guard might refuse. Untracked ignored files are always allowed, and tracked
    ones are listed through `-c`.
  - **Name filter.** When the expression is a plain AND chain (no `-o`, `-or`, `!`, `-not`, `(` or `,`),
    one awk keeps the paths whose last part matches every `-name` pattern (converted to a regex) and
    `-iname` pattern (case-insensitive, after `kfold_stream`).
  - **Type.** `-type f` drops folders; `-type d` drops files.
  - **Other tests are ignored**, which can only add matches: `-path`, `-size`, `-mtime`, `-prune`,
    `-maxdepth`, …
- **Folders.** For actions that remove folders, each folder between the start and a listed file whose name
  passes the filter is a target with flag `f`. Those actions are `-exec rm` with `-r`, `-R` or
  `--recursive`, `-exec rmdir`, and `-delete` without `-type f`. So a folder holding a `work.md` is refused
  (3.5). With `-L` or `-follow` (links followed), each start path is judged as a folder instead.
- **What the actions write.**
  - `-delete`: the matched paths are targets, as for `rm` (3.1, 3.2).
  - `-exec CMD …`: CMD is parsed as its own simple command by the existing verb cases, with `{}` standing
    for the matched paths. A CMD the guard doesn't parse stays allowed, as programs do (3.9:
    `-exec grep`).
  - A shell `-c` string there is spliced by item 5, with `{}` (and `$1`) unknown (3.8).
- **Paths through `cap_paths`.** The matched paths go through `cap_paths` (item 8), so the cost stays
  bounded.
- **Start folders the guard can't know.** After a `cd`, after a cd-like word, or for a run-time start
  word, there is one target per start: `<start>/<the -name pattern, or *>`. It is judged by the after-cd or
  run-time rule.
- **Cost.** `find . -name '*.pyc' -delete` is allowed in every phase, because only ignored files match
  (3.10).

### Item 4: `git stash` push
- **When.** The `stash` case (`:886-900`) handles a push: `git stash` with no subcommand, or `push`, `save`,
  or an option first. Not `list`, `show`, `drop`, `clear`, `create`, `store` or `branch`, and `pop` and
  `apply` stay as they are.
- **Options.**
  - `-u`, `--include-untracked`, `-a`, `--all` (they add untracked files);
  - `-k`, `--keep-index`, `--no-keep-index`, `-S`, `--staged`, `-p`, `--patch`, `-q`;
  - `-m <msg>` / `--message`, whose value is skipped;
  - `--pathspec-from-file`, which means the whole repository, as in the previous round;
  - `--`, after which come the pathspecs. With `save`, the rest of the words are the message.
- **The paths it rewrites.**
  - `git -C "$ROOT" diff --name-only -z HEAD -- <pathspecs or .>` (worktree and index against `HEAD`);
  - with `-u`: `git ls-files -o -z --exclude-standard --full-name -- <pathspecs>`;
  - with `-a`: the same without `--exclude-standard`.

  They are judged like `stash pop` paths, through `cap_paths "$ROOT/" false` (`:897`):
  - a `work.md` is refused in every phase (4.1, 4.2, 4.8);
  - code is blocked while code is (4.5, Q9);
  - docs are allowed (4.6, 4.7).
- **Pathspecs.** They are run from the folder the command runs in (`git -C "${gdir:-$PWD}"`), as git reads
  them. A pathspec the guard can't read (quoted text, a run-time word, after a `cd` or an unreadable `-C`)
  means the whole repository.
- **No `HEAD`.** Without a `HEAD` the git calls fail and give no target; `git stash` fails too.

### Item 5: shell `-c` strings
- **The cheap test.** A new pass runs on `cmd` before the heredoc drop, only when an in-process
  `[[ =~ ]]` finds a shell name followed by an option word holding `c`. The shell names are `bash`, `sh`,
  `zsh`, `dash` and `ksh`, optionally after a path.
- **Where a shell name counts.** Its awk tracks quotes and finds a shell name at a command-word position:
  - the start, or after `; & | ( ) { ! $(`, a backtick or a newline;
  - after wrappers and `NAME=value`;
  - after `xargs` and its options;
  - after `find`'s `-exec`, `-execdir`, `-ok` or `-okdir`;
  - after `env -S`.
- **Options.** The awk skips the shell's options (`-o <x>` and `+o <x>` take a value, and `--login`,
  `--norc` and the like don't) up to the first option word whose letters include `c`. The next word is the
  command string.
- **Reading the string.**
  - `'…'`: its text.
  - `$'…'` without a backslash: its text.
  - `"…"` or a plain word: its text, with `\"`, `\\`, `\$`, backslash-backtick and backslash-newline
    undone.
  - In a double-quoted or plain string, every unescaped expansion must be one the guard resolves: R1–R4,
    or a plain variable set earlier in the command. `bash -c "echo $HOME"` is readable (5.13).
  - Otherwise the string can't be read: `bash -c "$CMD"`, `"$*"`, an unknown `$var` inside, `$'…'` with
    escapes, or a substitution. The shell is then refused in every phase (M5; 5.11, 5.12), because the
    value is parsed as code, as with `eval`.
- **Splicing.** The string word is replaced by the plain word `__SH__`. The string's text is appended to the
  command as its own lines. Positional parameters in it (`$0`, `$1`, `$@`) are unknown, and so is the
  replace string of `xargs -I` or `find -exec` (`{}`). So `bash -c 'echo x > $1' _ src/a.js` is a
  run-time target (5.10).
- **Nesting.** The pass repeats for nested shells, up to three levels. Deeper is refused (M5).
- **What follows.** The appended text goes through every later pass: heredocs, `cd`, `eval` (5.9), targets
  (5.1–5.8).
- **A shell reading a heredoc** (Q5 (a)): `bash`, `sh` and the others with no script operand (or with
  `-s`) and a `<<` heredoc have the body spliced the same way. With a quoted delimiter (`<<'EOF'`) the body
  is literal. Unquoted, it follows the double-quoted rule (5.14).
- **Pipes and script files** into a shell stay programs, as today (5.15).

### Item 6
The run-time target rule above, R1–R5, and the lifting of item 1.

### Item 7: `nohup`, `xargs`, wrappers
- **Wrappers.** The wrapper loop (`:633-641`) and S1's skip list (`:225`) both skip the same wrappers with
  their options:

  | Wrapper | Options skipped |
  |---------|-----------------|
  | `nohup` | none |
  | `nice` | `-n N`, `-N`, `--adjustment=` |
  | `timeout`, `gtimeout` | `-k D`, `-s SIG`, `--preserve-status`, `--foreground`, `-v`, then the duration |
  | `stdbuf` | `-i`, `-o`, `-e` with a mode, joined or separate |
  | `sudo` | `-u -g -h -p -C -r -t -U -T` with a value; flags |
  | `doas` | `-u`, `-C` |
  | `env` | `-i`, `-0`, `-v`, `-u NAME`, `--unset=`, `-P path` |
  | `command` | `-p` |
  | `exec` | `-a NAME`, `-c`, `-l` |
  | `time` | `-p` |

  Some wrapper forms do more than run the command:
  - `command -v` and `-V` run nothing.
  - `env -C <dir>`, `env --chdir`, `sudo -D <dir>` and `sudo --chdir` change folder. They count as a `cd`
    (added to the `CD_REAL` grep, `:540-545`).
  - `env -S <string>` is read like a `-c` string (item 5).
  - GNU `/usr/bin/time -o <file>` writes `<file>`, which becomes a target (7.1, 7.2, 7.10 with Q7).
- **`xargs`** (handled in the same loop):
  - Its options are skipped. Flags: `-0 -r -t -p -x -o`, `--null`, `--no-run-if-empty`, `--verbose`,
    `--interactive`, `--exit`, `--open-tty`. With a value, joined or separate: `-n -L -P -s -d -E -a -I -i`,
    and the long `--max-args=`, `--max-lines=`, `--max-procs=`, `--max-chars=`, `--delimiter=`, `--eof=`,
    `--arg-file=`, `--replace=`.
  - The rest is the command (default `echo`). Its input is unknown (`$__IN__`):
    - with `-I R`, `-i` or `--replace`, `R` (default `{}`) in a word is replaced by it;
    - otherwise it is appended as the last operand.
  - Then the verb cases run as usual, and the run-time rule decides:

    | Command | Read as | Result |
    |---------|---------|--------|
    | `xargs rm` | `rm $__IN__`, last part `*` | Refused in every phase (7.3–7.5, 7.8) |
    | `xargs -I{} cp {} src/` | Writes `src/<name>`; a name holds no `/`, so `src/*` | Judged as code (7.6) |
    | `xargs grep` | Not a writer | Allowed (7.9) |
  - A `-a <file>` or `< file` input is unknown like a pipe (Q4 (a)).

### Item 8: over 1,000 paths
`cap_paths` (`:424-438`), over 1,000 distinct paths, no longer emits `__ANY__` straight away:
- The `work.md` names are emitted, as today.
- The rest are reduced in batches:
  - paths under the exempt paths are dropped with one `grep -vE "$EXEMPT_REGEX"`;
  - untracked git-ignored paths are dropped with one `git check-ignore -z --stdin` and one `git ls-files`
    that keeps the tracked ones, as `prime_paths` does (`:1032-1041`);
  - the distinct folders on the way are checked once each for a symlink (`[ -L ]`, in-process).
- `__ANY__` (code) is emitted only when a path remains, a symlinked folder was found, or a path is absolute
  or holds `..`. Otherwise nothing is.
- Both forms of a path read with `both` (`git apply` from a subfolder) are checked (8.1, 8.2; Q8).

### Messages
Each message is a reason line in the existing block message (`add`).
- **M1** (`__WORKMD_RT__`) "- `<word>`: a file name made when the command runs (a variable, $(…), a loop or
  xargs input); the guard can't tell which file it is, and it could be a work item's work.md, which only
  .oomm/oomm.sh writes. Write the path out, or set the variable to a plain path earlier in the same command;
  a glob or find … -exec is judged by what it matches."
- **M2** (`__FOLDER_RT__`) "- `<word>`: a folder name made when the command runs; it could be a work item's
  folder or one holding them, which the shell may not remove, move or replace. Write the path out."
- **M3** (`__ANY_RT__`) "- `<word>`: a file name made when the command runs, so the guard can't tell which
  file it names and it counts as code. Write the path out (an absolute path is fine); that is not a
  work-around:" followed by `edit_allowed`'s reasons.
- **M4** (`__RESTORE_RT__`) As `:1362`, with "a path made when the command runs" in place of "a relative
  path after a cd".
- **M5** "- `<shell>` -c: its command text is made when the command runs (or uses escapes the guard can't
  read, or nests shells more than three deep), so it could change folder or write any file, a work.md too.
  Write the commands themselves in a quoted string."

  For xargs input, `<word>` reads "the input of xargs `<verb>`".

### Refused in every phase: exact shapes and what they cost
| Shape (item) | Refused exactly when | Legitimate commands it blocks |
|--------------|----------------------|-------------------------------|
| A run-time file that could be a `work.md` (6, 7) | A write target's last part, read as above, could be `work.md` | `xargs rm`; `git ls-files '*.orig' \| xargs rm`; `git diff --name-only \| xargs sed -i ''`; `sed -i '' … $(grep -rl …)`; `while read f; do rm "$f"; done < list`; `echo x > "$1"`; `> "$OUT"`, `cp x "$dest"` or `tee "$LOG"` with a variable not set in the command; `> "out-$n.md"` |
| A run-time folder (6) | `rm -r`/`-d`, `rmdir`, `mv`, a `cp -R`/`ln` destination, `git rm -r` or `git clean` of a run-time folder whose last part is unknown or could be `.`, `..`, `docs`, `work` or an item id | `rm -rf "$BUILD_DIR"` (not set in the command), `rm -rf "$1"`, `mv "$a" "$b"`. Not `tmp=$(mktemp -d); …; rm -rf "$tmp"` (R3) |
| A shell `-c` string it can't read (5) | An unresolved expansion in a double-quoted or plain string, `$'…'` with escapes, a substitution, or more than three nested shells | `bash -c "$CMD"`, `sh -c "$*"`, `bash -c "cd $DIR && make"` with `DIR` not set in the command |

**Not refusals.** These are judged instead:
- `find` (by what it matches);
- `git stash` push (by the files it rewrites);
- quoted substitutions and `<<` (read as the shell reads them);
- `nohup` and the other wrappers;
- readable `-c` strings and heredocs fed to a shell;
- big patches.

**Wrong blocks removed** while code is blocked: 6.12–6.18, 8.1 and 8.2.

**New blocks while code is blocked** (correct ones, not refusals):
- writes the guard now sees (1, 2, 3, 5, 7);
- `git stash` that would rewrite code (4.5, Q9).

### Alternatives considered
| Option | Why not |
|--------|---------|
| 6: refuse every target holding an expansion | Refuses `> "$tmp"`, `> "$TMPDIR/x"` and `for f in src/*.js; do sed -i … "$f"; done` in every phase. R1–R5 make those exact instead. |
| 6: unmask every double-quoted body | `"a -> b"` would be read as a redirect again (the reason for the masking). R1 unquotes only bodies of path characters and references. |
| 6: run the substitution to learn its value | Runs command text from the command (standards §3). Only the read-only built-in shapes of R2–R4 are recognised by name. |
| 3: judge `find`'s start folders | Refuses `find . -name '*.pyc' -delete` in every phase (`.` holds work items), the reason it was recorded last round. Listing with `git ls-files` is exact for what the guard would refuse. |
| 3: run `find` without its actions | The expression can hold `-exec`, `-fprint` and `-fls`, which write. Running a filtered copy is fragile. `ls-files` runs nothing from the command. |
| 5: run the guard again on the string, in a child process | A whole hook run (about 70 ms) per string, and a second message to merge. Splicing reuses every pass for one awk. |
| 5: refuse every `bash -c` | Blocks `bash -c 'npm test'` (5.13), common in AI sessions. |
| 4: judge `git stash` as `git checkout -- .` (the repository folder) | Blocked in every command while code is blocked, even with only docs changed (4.7). The changed files are exact and cost two git calls. |
| 7: read `xargs`' input from a pipe | Not possible: the pipe's output exists only when the command runs. |
| 8: raise the cap | Moves the wrong block without removing it, and the cost grows with each path. |

## Decisions (ADRs)
n/a. The run-time rule was decided by the owner and is recorded in `work.md`. The change narrows one hook's
rule, is recorded in its header comment, the flow page and the CHANGELOG, and is undone by reverting the
commit.

## Interfaces and contracts
- The hook's input and exit codes are unchanged.
- Block messages M1–M5 are added.
- No configuration and no `lib.sh` interface changes (`kfold_stream` and `name_fold` are reused).

## Data and migrations
n/a.

## Security and privacy
This closes ways past the guard in every phase (items 1–7) and removes wrong blocks (6.12–6.18, 8.1, 8.2).

New git calls take only paths and parsed options from the command, always after `--`: `ls-files`, `diff`,
`check-ignore --stdin`. The guard never runs `find`, `xargs`, a shell, `mktemp`, `date` or any substitution
from the command, and never `eval`s command text (standards §3). A `-c` string is only read as text.

### Threat model
| Asset / entry point | Threat (STRIDE) | Mitigation |
|---------------------|-----------------|------------|
| A `work.md`, in every phase | Tampering through: a quoted `$(…)`, a `<<` hiding the next lines, `find -delete`/`-exec`, `git stash` push, `bash -c`, a run-time target, `nohup`/`xargs`, a wrapper with options | Items 1–7; an e2e case for each row |
| Code while approvals are missing | Elevation through the same shapes | The same |
| An approval or reset not yet committed | Repudiation: `git stash` (push) or `git stash -u` takes it away | Item 4 |
| The hook itself | Denial of service: a huge tree under `find`, a huge stash, deep nesting, a long command pushes the hook past 30 s (a timed-out hook doesn't block) | One `ls-files` per command, `cap_paths`, a nesting limit of 3, QA timings |

**Residual** (into the known issues):
- a run-time value after a folder outside the repository that climbs back in with `..` (if Q1 (a));
- the output of file-listing commands (refused, not judged: Q3);
- pipes and script files into a shell (Q5);
- links made by other programs, and hard links made earlier (unchanged);
- the hook's `TMPDIR` and folder differing from the shell's (**Assumption** in R2).

## Observability
n/a: the block message is the only output.

## Performance and reliability
Today's costs are in `requirement.md` (mean of 10 hook calls; read-only about 65–75 ms, single-target
writes 111–211 ms).

| What | Cost |
|------|------|
| Read-only commands | Unchanged when they hold no `$`, backtick or `eval`: the new fast-path alternatives and the shell test are in-process `[[ =~ ]]` tests. With a substitution: lifting is inside the existing masking awk, and the heredoc rewrite is still one awk. `bash -c 'npm test'`: one extra awk for the splice (a few ms). |
| Per write | R1–R5 are string work plus at most one `sed` per known name (as `:84`), run only after the fast path. The run-time rule in `emit` is string work. `ITEM_IDS` adds one glob when the command holds `$`. |
| `find` | One `git ls-files` and one awk per command. |
| `git stash` push | Two or three git calls. |
| `xargs`, `nohup`, wrappers | String work. |
| Over the cap | One `grep`, one `check-ignore` and one `ls-files`. |

**Targets** (QA measures them against `main` on the same fixture):
- read-only commands within 5 ms of today: `ls -la src`, `git status`, `nohup npm test &`,
  `find . -name '*.md'`, `git ls-files | xargs grep foo`, `bash -c 'npm test'`, `echo $((1<<2))`;
- a single-target write within 20 ms of today: `echo x > docs/n.md`, `echo "$(date)" > docs/n.md`,
  `echo x > src/a.js`, `rm -rf dist`, `sed -i '' … docs/n.md`, `git checkout main`, `git stash list`;
- worst cases under 5 s each:
  - a `find . -name '*.md' -delete` over 10,000 tracked files;
  - `git stash -u` with 10,000 untracked files;
  - a 5,000-path docs patch (now judged, not capped to code);
  - three nested `bash -c`.

**Reliability.** A git call that fails gives no target where git itself would fail (no `HEAD`), and "the
repository folder" where the guard can't tell.

## Rollout and rollback
- **Rollout.** Ships in the next release; projects get it with `oomm.sh upgrade`. No settings, data or
  migration.
- **CHANGELOG.** It lists the new refusals and what to write instead (*Refused in every phase*), and the
  wrong blocks removed.
- **Rollback.** Revert the commit(s).

## Cost
n/a.

## Risks
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| The run-time rule refuses everyday implement-phase commands (`… \| xargs sed -i`, `sed -i … $(grep -rl …)`) | High | A retry per command | Each message says what to write instead (a glob, `find … -exec`, the path written out); the cost list goes in the CHANGELOG; Q3 offers to judge listers instead |
| Lifting substitutions or the heredoc rewrite mis-splits a word or a body | Medium | A missed or wrong block | Test-first cases per shape; every existing e2e case unchanged; QA runs the previous round's probes on `main` and the branch |
| R2: the hook's `TMPDIR` or folder isn't the shell's | Low | A temp write judged as another folder | **Assumption** recorded; the guard already relies on it for `HOME` and relative paths |
| `git ls-files` over a huge repository for `find` | Low | Hook timeout, which doesn't block | QA times 10,000 files; ignored trees (`node_modules`) aren't listed |
| `find` tests the guard ignores (`-path`, `-prune`) | — | Over-approximation only | Ignoring a test can only add matches |
| Bash 3.2, BSD tools | — | — | No `${x,,}` or `mapfile`; awk patterns tested under BSD awk; `git ls-files --full-name` and `check-ignore --stdin` exist in git ≥ 2.x |
| The installed edit hook reads `+++ b/<path>` lines in an edit's text as targets (`docs/known-issues/2026-12-11-edit-hook-reads-patch-headers-in-a-write-s-text-as.md`) | High | The implementer is blocked | Build patch text at run time in the tests (`mkpatch`, `e2e.sh:200`) |

## Tests (`tests/e2e.sh`, written first)
**Conventions.** "now" fails today and proves the fix; "kept" passes before and after. The helpers are
`gbash`, `gmsg`, `mkpatch` and `t`.

**Where the cases go.**
- No work item: a new block "the shell guard: run-time targets and the rest
  (docs/work/2026-12-12-guard-runtime)" after `e2e.sh:327`, before `:329`.
- F-1 at implement: after the round-2 block, before the cost cases at `:625`.
- Timing: next to `:625-639`.

**Fixture notes.**
- `$W` (and so the repository) is under `$TMPDIR` (`tests/lib.sh:18`). A case must not copy into
  `$TMPDIR/` itself (see the *Fixture artifact* note in `requirement.md`).
- Patches are written at run time with `mkpatch`.
- The 1,001-path patches are generated in a loop, as at `:626`.
- Stash cases start from a stated change and undo it (`git checkout -q -- …`; `rm -rf` of a new folder).

**No work item.**

| Item | now: 2 | now: 0 | kept: 0 | kept: 2 |
|------|--------|--------|---------|---------|
| 1 | 1.1, 1.3, 1.4 | — | 1.8, 1.9 | 1.7 |
| 2 | 2.2 | — | 2.6, 2.8, 2.9, 2.11, 2.12, 2.13 | 2.7, 2.10 |
| 3 | 3.1, 3.3, 3.7, 3.8 | — | 3.9, 3.10, 3.11 | — |
| 4 | 4.5 (Q9), 4.8 | — | 4.6, 4.7, 4.9, 4.10 | — |
| 5 | 5.1, 5.4, 5.8, 5.9, 5.10, 5.11, 5.12, 5.14 (Q5) | — | 5.13, 5.15 | — |
| 6 | — | 6.12–6.17 | 6.20, 6.22, and 6.18 if Q1 (a) | 6.10 |
| 7 | 7.1, 7.3, 7.6, 7.8, and 7.10 (Q7) | — | 7.9 | 7.11 |
| 8 | — | 8.1, 8.2 | 8.3 | 8.4 |

Message checks with `gmsg`:
- M1: `xargs rm` contains "a file name made when the command runs";
- M2: `rm -rf "$BUILD_DIR"`;
- M3: `echo x > "$OUT"` contains "counts as code";
- M5: `bash -c "$CMD"`.

**F-1 at implement.**

| Item | now: 2 | kept: 0 | kept: 2 |
|------|--------|---------|---------|
| 1 | 1.2, 1.5 | — | 1.6 |
| 2 | 2.1, 2.3, 2.4, 2.5, and 2.14–2.17 (Q6) | — | — |
| 3 | 3.2, 3.4, 3.5, 3.6 | 3.10, 3.12 | — |
| 4 (with an uncommitted change to F-1's `work.md`) | 4.1, 4.2 | 4.3; 4.4 once committed | — |
| 5 | 5.2, 5.3, 5.5, 5.6, 5.7 | — | — |
| 6 | 6.1, 6.2, 6.3, 6.5–6.9, 6.23 | 6.11, 6.21, and 6.19 if Q1 (a) | 6.4 |
| 7 | 7.2, 7.4, 7.5, 7.7 | — | — |
| 8 | — | 8.6 | 8.5 |

**Timing.**
- `find . -name '*.md' -delete` over 2,000 tracked files: under 5 s.
- `git stash -u` with 2,000 untracked files: under 5 s.
- A 1,500-path docs patch, allowed while code is blocked, judged in under 5 s.

**Suite and QA.**
- All existing cases pass unchanged under bash 5 and `OOMM_TEST_BASH=/bin/bash`, on macOS and Linux.
- QA checks:
  - every row of `requirement.md` against `main` and this branch;
  - the previous round's probes;
  - that the only commands `main` allows and this branch refuses are the shapes in *Refused in every phase*
    (plus writes now seen);
  - the timings against the targets above.

## Knowledge base impact
| Page (docs/…) | Create / update | What changes | Done |
|---------------|-----------------|--------------|------|
| `known-issues/2026-12-11-shell-guard-a-redirect-inside-a-double-quoted-comm.md` | update | `status: fixed`, `work_item:` set | |
| `known-issues/2026-12-11-shell-guard-inside-arithmetic-is-read-as-a-heredoc.md` | update | `status: fixed`; note the quoted, here-string and comment forms (fixed too if Q6 (a)); `work_item:` | |
| `known-issues/2026-12-11-shell-guard-find-delete-and-find-exec-rm-are-not-p.md` | update | `status: fixed`; `work_item:` | |
| `known-issues/2026-12-11-shell-guard-git-stash-push-is-not-checked.md` | update | `status: fixed`; `work_item:` | |
| `known-issues/2026-12-11-shell-guard-bash-c-and-sh-c-strings-are-not-read.md` | update | `status: fixed` for `-c` strings and heredocs fed to a shell; pipes and script files stay as programs (Q5), said in the page or a new entry | |
| `known-issues/2026-12-11-shell-guard-a-target-made-when-the-command-runs.md` | update | `status: fixed`; correct the repro (6.4 was already blocked; 6.3 is the real one); the residual of Q1 (a) and Q3, if taken, moves to the umbrella issue | |
| `known-issues/2026-12-09-shell-guard-misses-and-misjudges-targets-and-bare-.md` | update | "What's left": drop the pointers to the closed issues; add the residuals (Q1, Q3, Q5); list what this item fixed or refuses | |
| `architecture/flows/edit-guard-and-pr-check.md` | update | Row 4: lifted substitutions, `<<` detection, `find`, `git stash` push, `-c` strings, run-time rule R1–R5, wrappers, `xargs`. Row 5: run-time markers, the cap. *Failure handling* "can't be parsed" row: the new refused shapes. Line references, `last_reviewed` | |
| `architecture/data-model.md` | update | *Protected fields* row (`:109`): `work.md` through `find`, `git stash` push, `-c` strings, run-time targets; line references | |
| `quality/test-strategy.md` | update | The e2e count from this item's QA | |
| `CHANGELOG.md` | update | Unreleased: a Fix entry (items 1–8); the new refusals and what to write instead; the wrong blocks removed | |
| `template/.oomm/hooks/guard-bash.sh` header (`:2-17`) | update | The forms it now recognises, and the refused shapes added | |

## Follow-ups (out of scope)
- Judging the output of file-listing commands (`grep -rl`, `git ls-files`, `rg -l`) as "files under the
  folders they name", if Q3 (a) is taken and the refusal proves costly. This would be a
  `docs/improvements/` entry, measured after release.
- `docs/improvements/2026-12-10-shell-guard-cost-of-many-plain-targets-is-unbounde.md` stays open. Plain
  targets are still judged one by one; `find`, `stash` and patch paths are batched.
- `docs/known-issues/2026-12-11-edit-hook-reads-patch-headers-in-a-write-s-text-as.md` (G7 of the previous
  round) is untouched.

## Questions
| # | Question | Options | Recommendation | Answer |
|---|----------|---------|----------------|--------|
| Q1 | Item 6: a run-time name after a folder outside the repository (`/tmp/oomm-$name.log`, `cp x "$TMPDIR/$f"`). Only a value holding `..` could climb back into the repository. | (a) Take the value to stay in that folder: judged as `<folder>/*`, outside, allowed; the `..` case recorded as a residual. (b) The rule as written: "any file" (blocked while code is), and refused in every phase when the last part could be a `work.md` (`> "/tmp/$f"`). | (a): climbing out of `/tmp` with `..` in a variable is as deliberate as the shapes the guard already lists as residual, and (b) blocks common temp-file writes. | (a), Hem 2026-12-11 |
| Q2 | Item 6: let the guard work out the values it can know (R1 quoted plain variables, R2 `$TMPDIR`, `$PWD`, `$(pwd)`, `$(git rev-parse --show-toplevel)`, R3 `$(mktemp)`, R4 values without `/`, R5 `for` loop variables)? | (a) All of R1–R5. (b) R1–R3 only (loops over globs are then refused in every phase: `for f in src/*.js; do sed -i … "$f"; done`). (c) None (every unknown target refused). | (a): they turn today's wrong blocks (6.12–6.17) into allowed and keep the decided rule from refusing everyday loops. | (a), Hem 2026-12-11 |
| Q3 | Item 6: the output of file-listing commands (`sed -i … $(grep -rl old src)`, `git ls-files '*.js' \| xargs sed -i ''`) is unknown, so it is refused in every phase as decided (6.23, 7.5). | (a) Refuse as decided; the message points to a glob or `find … -exec`, which the guard judges exactly. (b) Also read `grep -l`/`-r`, `rg -l`, `git ls-files`, `git diff --name-only`, `find` and `ls` output as "files under the folders they name" and judge those folders (more parsing, fewer wrong blocks). | (a) now, with (b) recorded as an improvement to measure after release: (b) is a new parser for each tool, and the retry is one command. | (a), Hem 2026-12-11 |
| Q4 | Item 7: `xargs` reading a list file (`xargs rm < list`, `xargs -a list rm`). | (a) Unknown like a pipe: refused in every phase when the command could write a `work.md`. (b) Read the file (xargs' quoting rules) and judge each name, capped. | (a): rare, and the retry (name the files) is easy. | (a), Hem 2026-12-11 |
| Q5 | Item 5: a shell reading its script from a heredoc (`bash <<EOF … EOF`), a pipe (`… \| sh`) or a file (`bash -s < x.sh`, `bash x.sh`). | (a) Splice heredoc bodies like `-c` strings; pipes and script files stay programs, as today. (b) Also refuse a pipe into a shell with no script operand, in every phase (blocks `curl -fsSL … \| sh` installers). (c) Leave all of them as programs. | (a): the heredoc body is in the command and costs nothing to read; pipes and files are scripts like any other. | (a), Hem 2026-12-11 |
| Q6 | Item 2: the same awk also hides lines after `<<` in quotes, a here-string (`<<<word`) or a comment (2.14–2.17, found while reproducing). | (a) Fix here (the rewrite covers them). (b) Fix only arithmetic and record the rest. | (a): one rewrite, the same tests. | (a), Hem 2026-12-11 |
| Q7 | Item 7: wrappers with options (`nice -n 5`, `timeout 5`, `sudo -u x`, `env -i`, `command -p`, `time -p`, `stdbuf -oL`, `exec -a`) and bare `nice` hide the command after them in every phase (7.10, found while reproducing). | (a) Take here, with `nohup`. (b) `nohup` only; record the rest. | (a): the same loop, and each is a way past the guard in every phase. | (a), Hem 2026-12-11 |
| Q8 | Item 8: over 1,000 paths. | (a) Drop exempt and ignored-untracked paths in a batch; count as code only if any other path remains. (b) Judge every path by its path-rule key (exact for a test tier too, which (a) still counts as code; more code and cost to measure). | (a): fixes the reported wrong blocks (8.1, 8.2) for three processes. | (a), Hem 2026-12-11 |
| Q9 | Item 4: `git stash` that would rewrite code files while code is blocked (4.5). | (a) Blocked, like `git checkout -- <those files>`. (b) Only a `work.md` refused; code allowed. | (a): it writes code files, and the rule is the same as for `git checkout`. | (a), Hem 2026-12-11 |

## Approval
Recorded by `oomm.sh approve`, not here: who and when in `work.md`, their words in `log.md`.
