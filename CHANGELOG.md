# Changelog

What changed in each release of Oomm, newest first. To upgrade a project, run `bash .oomm/oomm.sh upgrade`,
review the diff and commit it. A release that needs you to do something says so under **Upgrade notes**.

## v1.2.9 (2026-12-14)

**Upgrade notes:** nothing to do. The shell guard now refuses some commands it used to let through, mainly a
write to a path held in a variable or made when the command runs (`> "$OUT"`, `$(…)`) while code or records are
protected. Each refusal says what to write instead, usually the path itself.

- **Fix: the shell guard reads what a command makes when it runs.** These used to get a write past the
  guard, a `work.md` too:
  - A redirect inside a quoted command substitution (`echo "$(echo x > src/a.js)"`): `$( )`, backticks,
    `<( )` and `>( )` are read as commands, quoted or not.
  - `<<` inside arithmetic (`$((1<<x))`), quotes, a here-string or a comment, which hid the lines after it.
  - `find -delete`, `-exec`, `-execdir`, `-ok` and `-fprint`: judged by the files `find` could match (tests
    after the action don't narrow it; `-exec` of `rm -r`, `rmdir`, `mv`, `git mv`, `cp -R` or `ln` judges
    the folders it matches too), so
    `find . -name '*.pyc' -delete` stays allowed when only ignored files match.
  - `git stash` (push, `save`, `-u`, `-a`): judged by the files it rewrites or removes, like `git checkout`.
  - `bash -c '…'` and `sh -c '…'` (also `"bash" -c`, `bash -c -- '…'`, `bash --rcfile X -c`, `zsh --emulate sh -c`, after `xargs`,
    `find -exec` or `/usr/bin/env`, and `env -S`, `-S'…'`, `-iS` or `--split-string`), a heredoc fed to a shell (`bash <<EOF`),
    and a `trap` action (`trap 'rm -rf docs/work/F-1' EXIT`): their commands are read. A pipe into a shell and a script file stay programs.
  - Targets made when the command runs (`f=docs/work/F-1/work.md; echo x >> "$f"`, `> "$OUT"`, `xargs rm`).
  - `nohup`, and wrappers with options (`nice -n 5`, `timeout 5`, `sudo -u x`, `sudo --user x`, `sudo -nu x`, `env -iu X`, `timeout -vs KILL 5`, `env -i`,
    `command -p`, `time -p`, `stdbuf -oL`, `exec -a`), also named by a path (`/usr/bin/env`), which hid the
    command after them in every phase; GNU `time -o <file>` writes its file (`-f FORMAT` is a value).

  Values the guard can work out are used, so these are no longer blocked by mistake: `tmp=$(mktemp); … >
  "$tmp"`, `> "$(mktemp)"`, `> "$TMPDIR/x"`, `> "$PWD/docs/n.md"`, `> "docs/log-$(date +%F).md"`, `for f in
  docs/*.md; do sed -i '' … "$f"; done` (each word judged on its own, up to 64 copies in all; past that, as a brace list
  of its words; in a loop's body, even when another loop sets the same variable, unless the body may set it), a quoted variable set
  earlier in the command (where it is surely set: not after `&&` or `||`, inside `( )`, a function, `if` or a
  loop, or as `f=x cmd`; and only while every command before the use is on an allow-list of commands that
  can't set shell variables: `echo`, `printf` without `-v`, `cat`, `cp`, `git`, `npm`, `test`, `cd` and the like,
  a program named by its path, plain assignments, `set` with only `-e`, `-E`, `-f`, `-u`, `-v`, `-x`, `-C` and
  `-o pipefail` (and the like), `shopt` without `expand_aliases`, `kill`, `wait` without `-p`, a `trap` on `EXIT` only or whose
  action is made of such commands (a variable used in a trap action counts only when set once before the
  `trap`), `IFS=` before a command that isn't a special or declaration builtin (`IFS= read -r l`),
  and the tool managers `nvm`, `pyenv`, `rbenv`, `sdk`, `direnv` and `asdf`, unless the command defines a
  function or alias (zsh `() { … }` too); `read`, `getopts`, `unset` and `local` set only the names written
  out after them (`cd` sets `PWD` and `OLDPWD`), and `${f:=…}` only `f`; after anything else (`declare`, `.`,
  `source`, `conda`, `mise`, an unknown name, a name not written out, an `IFS` assignment on its own,
  `set -k`, any other `${…=…}` such as `${!n:=…}`, arithmetic that may assign such as `((f = 5))` or `f++`),
  or with a second setter, it stays a name made when the command runs; inside a `bash -c`, `sh -c`, `env -S`
  string or a heredoc fed to a shell, only values set in the string itself count, as the child shell sees
  only exported variables),
  and a name after a
  folder outside the repository (`> "/tmp/oomm-$name.log"`). A big patch, stash or `find` (over 1,000
  paths) of `docs/` or ignored files no longer counts as code.

  **New refusals, in every phase,** each with a message saying what to write instead:
  - A file name made when the command runs that could be a `work.md` (`xargs rm`, `sed -i '' … $(grep -rl
    …)`, `> "$1"`, `> "$OUT"` with `OUT` not set in the command): write the path out, set the variable to a
    plain path in the same command, or use a glob or `find … -exec`, which are judged by what they match.
    Other such names count as code (blocked while code is).
  - Removing, moving or replacing a folder named when the command runs (`rm -rf "$BUILD_DIR"` with
    `BUILD_DIR` not set in the command), unless it is a `mktemp -d` folder.
  - A shell `-c` string or `trap` action the guard can't read (`bash -c "$CMD"`, `trap "$CMD" EXIT`,
    `trap "rm -rf $tmp" EXIT`, `$'…'` with escapes, more than three nested shells): write the commands
    themselves in single quotes (`trap 'rm -rf "$tmp"' EXIT`); a value spliced in when the trap is set is
    read again as commands when it runs.
  - A command over 64 KiB, one nested more than 32 levels deep, and one a parsing step fails on (the guard
    fails closed): split it, or write a long file with the edit tool.
  - A raw `\002` control byte, which the guard uses to mark what it works out (as a raw `\001` already is).

  Still known issues: links made by other programs, a run-time value that climbs out of a temp folder with
  `..`, the output of file-listing commands (refused rather than read), pipes into a shell, programs
  such as `flock`, `watch` or `parallel` that run a command, and `rsync`'s destination.
- **Fix: Slack and Teams webhook address no longer on the command line.** `oomm.sh notify` used to pass
  the webhook address to `curl` as an argument, where anyone who can list processes on the machine or
  runner could read it. It now goes to `curl` on standard input, as the tracker's token already does.
- **Fix: the shell guard and `cd`.** A file written after a `cd` in the same command (for example `cd
  docs && echo x > ../src/a.js`) was judged as if the command hadn't moved, so a code file could slip
  through. Now, once a command contains `cd`, `pushd` or `popd`, each relative file it writes counts as
  "could be any file": blocked while code may not change, allowed once it may. Absolute paths are judged
  as before, and the block message says to use one. This also blocks relative writes to `docs/` or
  git-ignored files after a `cd` (`cd /path/of/repo && …` included) while code may not change. `git
  checkout <branch>` after a `cd` stays allowed (unless a file or folder has that name, or the branch
  exists only in another repository), a `work.md` is still refused after a `cd`, and commands after shell
  keywords (`if`, `then`, `else`, `do`, `while`, `{`, `!`, `time` and the like) are now checked too.
  Code in a repository that lives in a temp folder (`/tmp`, `$TMPDIR`) is no longer mistaken for a temp file
  (any spelling of its path counts: see the next entry).
- **Fix: the shell guard's remaining gaps.** It now also judges:
  - `git rm`, `git mv`, `git clean`, `git reset --hard`/`--merge`/`--keep`, `git stash pop`/`apply`, `patch`,
    `git apply` and `git am`, by the files they touch, also after git's global options (`git -C`, `-c`).
  - Commands spelled another way (`\rm`, `/bin/rm`, `s''ed`), hard links, readable zsh glob syntax, and
    tracked files that match an ignore rule (no longer treated as ignored).
  - `work.md` and `docs` spelled with letters macOS folds (U+212A for `k`, U+017F for `s`), before the file
    exists, in the shell guard and the edit guard.
  - Redirects such as `2>/dev/null` after the files of `sed -i`, `cp` or `install`, which were read as files
    (a wrong block, and with `cp` a way to overwrite a `work.md`).
  - A shell function, alias, `source` or `.`, which counts as a `cd`.

  **New refusals, in every phase,** each with a message saying what to write instead:
  - `eval` (`eval "$(ssh-agent -s)"` included).
  - A command name made when the command runs (`$EDITOR file`, `$(which python3) x.py`): write the name out.
  - A patch piped in (`git diff | git apply`): save it to a file first.
  - A write through a link the same command makes.
  - A zsh group the guard can't read.
  - A raw `\001` byte.
  - `..` or `/` in a brace list past the guard's 64-word budget.
  - After a `cd`, removing, moving or copying a relative `.`, `..`, `docs`, `work` or an item id.

  Still known issues: links made by other programs, and the edit hook reading patch text (targets built
  at run time, `bash -c`, `find -delete` and `git stash` push are fixed in the entry above).
- **Tests: no more random `related` failures.** After a commit, git 2.5x may start a repack in the
  background; on a busy machine several overlapped the speed test's 200 commits and deleted objects they
  still needed ("could not parse HEAD"). The test suites now turn git's auto maintenance off. Nothing
  changes for your own repositories.
- **Fix: more ways past the shell guard, and two wrong blocks.** The shell guard now judges the file the
  shell will really write:
  - **Redirects:** `>|`, `>&file` and zsh's `>!`, `>>|` and `>>!` are seen (`>&2`, `2>&1` and `>&-` are
    not files).
  - **The home folder:** `~/…`, `$HOME/…` and `${HOME}/…` are the home folder, so writing there is no
    longer blocked, and `~/../…` back into the repository is judged as the repository. If the command
    could change `HOME`, or for `~user`, the target counts as "could be any file".
  - **Paths are resolved:** a symlink inside the repository, the repository written through a symlink
    (`/tmp/…` for `/private/tmp/…`), in another letter case on a case-insensitive file system, or
    opened through a symlinked folder (`$PWD`, `OOMM_ROOT`) is judged as the file it reaches. The edit
    guard does the same.
  - **Folders are judged by what they hold:** `git checkout -- docs` and `git restore docs` are allowed;
    `git checkout -- .`, `rm -rf <the repository>` and other writes to the repository folder count as
    code. A folder holding work items' records can't be removed or replaced from the shell in any phase
    (`rm -rf docs/work/<id>`, `mv` it away, `cp -R x/ docs/work/<id>`), and `git checkout`/`git restore`
    of one is refused while a `work.md` in it has uncommitted changes (it would undo `oomm.sh`'s record).
  - **`cp`, `mv`, `install`, `ln`:** a copy into a folder is judged as `<folder>/<name>` (`cp x
    docs/work/<id>/` with `x` named `work.md` is refused, `cp notes.md docs/` is allowed), `-t` names the
    folder, and `mv` also removes its sources (`mv src/a.js /tmp/` counts as changing code).
  - **`git checkout`/`git restore` operands** are paths whether or not they exist (a deleted file, a
    glob); a pattern counts as the repository folder. A branch or commit (local, or on a remote) stays
    allowed; a glob is never read as a branch (`git checkout *` is a path). `git restore --staged` (`-S`)
    without `--worktree` only changes the index, so it no longer counts as a write; with both and no
    `--source` it restores from `HEAD`, so a staged `work.md` change counts too. Unique prefixes of the long
    options (`--so=HEAD`, `--st`, `--wo`) are read as git reads them.
  - **Case and globs:** `WORK.md` is refused like `work.md`, and a glob or brace list is also judged by the
    files it matches (`docs/work/<id>/w*`, `docs/**/work.md`). A comma list in braces is expanded the way
    the shell does (`docs/work/<id>/{plan,requirement}.md` is allowed, `{work,x}.md` refused); `{x..y}`
    still counts as any name. The brace lists of one command expand to 64 words at most, all together (so
    a long command can't run past the hook's time limit); a list not expanded (past that budget, or over 64
    words) is judged as written and with each list read as `*` (`src/{a.js,x/tests/y}` counts as code
    under a `test` item, not as a test file). After a `cd`, a relative name that could be a `work.md` (`WORK.md`, `w*`,
    `*`) is refused in every phase; write an absolute path instead.
  - **Other spellings of `work.md`:** `wor\k.md`, `work.md""`, `work.md''`, `$'work.md'` and `$"work.md"` are read as the
    shell reads them; a `$'…'` name with escapes the guard doesn't decode counts as "could be any file"
    and its unread part as any name. So does a spelling the file system folds to `work.md` or an item
    folder (`worK.md`, `docs/worK/<id>` with `K` = U+212A KELVIN SIGN on macOS's APFS).
  - **A `\001` byte** in the command (the guard's internal record separator) could hide a redirect; such a
    command now counts as "could be any file".
  - **New work item folders:** a folder copied, moved or linked to `docs/work` or `docs/work/<x>` (`cp -R
    /tmp/x docs/work/`, `mv /tmp/x docs/work/G-9`, `mv /tmp/x docs/work/G-9/` when `G-9` doesn't exist yet,
    `ln -s`) is refused in every phase, as is any source
    that could be a folder (one that doesn't exist yet). Copying a file into an item folder is judged as
    before.

  New wrong blocks, each a retry: `git checkout -- docs` while an `oomm.sh` record is uncommitted, `rm` of
  a symlink to code, `touch` on an item folder, `cd build && rm -rf *`, `exec >&"$fd"` (a quoted
  descriptor counts as "could be any file" while code may not change), `mv` or `cp -R` of a not-yet-made
  file straight into `docs/work/`, a `$'…'` name with escapes that could match a folder holding work
  items (`echo x > $'\x61'` at the repository's top), a `$'…'` name with escapes even outside the
  repository while code may not change (`echo x > /tmp/$'x\ty'`: it counts as "could be any file"), and
  escaped glob or brace characters in a target (`a\*.js`, `\{a,b\}`), which are judged as a glob.

## v1.2.8 (2026-12-09)

- **Shorter AGENTS.md.** Every assistant reads `AGENTS.md` on every request, so it now holds only what
  every request needs (about 40% fewer words). Details a step needs sometimes are in the new
  `.oomm/PROCESS.md`: models, the quick start per role, more commands, approval details, expedite,
  after merge, tracker, and where the rules are enforced. The skills point there.
- **Fix: a finished work item and its code.**
  - **Commit before approving the release.** `approve <id> release` refuses while code is uncommitted:
    the approval freezes the code as committed.
  - **Clear message after an item is done.** The commit hook and the editing hooks say an item is done
    (and its code frozen), with how to reopen it. They used to say "No active work item".
  - **Items without a release gate close and merge cleanly** (a tier whose release stage was turned
    off). Closing one needs the code committed; its pull request then passes the check while the code is
    unchanged since the item closed, and fails if code changed after. A `test` item is still held to
    test files.
- **File names with accents** (`docs/café.md`) count as what they are. Git used to quote them, so a
  docs page could be taken for code.
- **Routing evals work in any project.** The eval runner gives its fixtures Oomm's default tiers, so a
  project that turned the initiative tier off no longer sees 9 false failures.

**Upgrade notes:** commit the code before approving a release or closing a work item
(`approve` and `advance` now ask for it).
Project-specific instructions stay in `AGENTS.md` outside the Oomm markers, as before.

## v1.2.7 (2026-12-09)

Not tagged or published on its own: these changes ship in v1.2.8.

- **Options are not notes.** `advance`, `reset` and `wait` refuse a note that starts with `--` (it was
  saved as the note), and `--help` after any command prints that command's usage and changes nothing
  (`oomm.sh advance --help`, or `oomm.sh help advance`). `new` refuses an option in place of the id,
  tier, title or an option's value, and an option given without its value fails instead of hanging.
- **Better request hints.** "First, tell me what…" and other questions that open with a filler word are
  read as questions, and a report relayed from another agent (a reviewer's verdict, say) gets its own
  hint: act on its findings, never record an approval from it.
- **Small fixes.** A new work item's heading is its title (it stayed `# <title>`), and `#` is kept in
  log notes ("merged in #17").
- **Fix: closing a work item before merging failed the pull request check.** Once the retro moved an item
  to done, the check said the branch had no work item. A branch whose items are all done with an
  approved release now passes (the release check still holds the code to what was approved).
- **Related context.** `oomm.sh related <id>` lists the docs pages (ADRs, known issues, improvements,
  architecture) and past work items that share code with a work item, most shared first. The intake,
  plan, implement and review skills and the reviewer run it, so assistants read the few pages that
  matter instead of browsing `docs/`. See [Related context](SETUP.md#related-context).
- **Times in the work log.** New `log.md` rows are stamped in UTC to the minute (`2026-12-07T10:15Z`), so
  delivery metrics measure approvals and stages in minutes and hours instead of whole days; `--json`
  gives hours. The approvals audit shows the time too. Older rows keep their dates and still count.
- **Wording.** The hook message says "an initiative", not "a initiative".
- **The assistants know the new reports.** `AGENTS.md` lists `metrics`, `audit`, `status --html` and
  `notify`, and `oomm-init` offers Slack or Teams messages for a team. The guides cover the terminal setup,
  the dashboard, delivery metrics, the approvals audit and the messages.

**Upgrade notes:** nothing to do.

## v1.2.6 (2026-12-07)

- **Delivery metrics.** `oomm.sh metrics` reports cycle time per kind of work, how long each stage waits for
  its approval (and what waits now), time in each stage, and rework (reopened items and the reopen rate,
  kinds of work changed, hotfixes expedited), from every work item's history on every branch. See
  [Delivery metrics](SETUP.md#delivery-metrics).
- **Approvals audit.** `oomm.sh audit` lists every approval, expedite, reopening and change of kind with
  who, when, their exact words, where they said it and who recorded it, as Markdown, CSV or JSON, for a
  period or for chosen items. See [Approvals audit](SETUP.md#approvals-audit).
- **Slack and Teams messages.** With a webhook in the repository secrets `OOMM_SLACK_WEBHOOK` or
  `OOMM_TEAMS_WEBHOOK`, the GitHub workflow posts the work waiting on someone every weekday morning, and on
  each push to a pull request posts who its work now waits on and what was approved. Team members can
  have a Slack member ID so they're mentioned. `oomm.sh notify` posts from a terminal. See
  [Slack and Teams messages](SETUP.md#slack-and-teams-messages).

**Upgrade notes:** the upgrade adds the message steps to `.github/workflows/oomm.yml`; nothing is posted
until you add a webhook secret. `config.json` gets `"notify": {"digest": true, "changes": true}`.

## v1.2.5 (2026-12-07)

- **Set up the process in a terminal.** `oomm.sh init` asks the setup questions without an AI tool: it shows
  what it found in the repository and offers the recommended setup (a description, solo or team, the team's
  roles and members, the AI tools), or walks through the project, process, team, delivery and integration
  questions. Every question has a recommended answer, and nothing is saved until the settings validate.
  A first install at a terminal offers it; it's never offered in CI, a pipe or an upgrade, and `--no-init`
  skips it. The questions live in `.oomm/init-questions.json`, which `oomm-init` uses too.
  See [In a terminal](SETUP.md#install-2-minutes).

**Upgrade notes:** nothing to do. `bash .oomm/oomm.sh init` changes an existing setup one section at a time.

## v1.2.4 (2026-12-07)

- **A team dashboard.** `oomm.sh status --html <file>` writes the board as one web page, for people
  without a terminal: each item's stage and progress, who it's waiting on, its approvals and what's overdue,
  with search and filters. It loads nothing from elsewhere and shows names without email addresses. The
  GitHub workflow builds it every weekday and keeps it as a download on the run; `"dashboard": {"pages": true}`
  also publishes it to GitHub Pages. See [The team dashboard](SETUP.md#the-team-dashboard).

- **Signed approvals.** With `process.require_signed_approvals`, the pull request check accepts a new
  approval only from a commit the approver signed with their own SSH or GPG key (checked by GitHub, or by
  git against `.oomm/allowed_signers` on the default branch), or from their `/oomm` comment on the pull
  request. A typed git name or email no longer counts as proof. `oomm-init` asks about it, `oomm.sh doctor`
  says whether a clone signs, and the pre-commit hook warns before an unsigned approval is committed.
  See [Signed approvals](SETUP.md#signed-approvals).

- **A demo.** `demo/make-demo.sh` builds a small to-do API whose fictional team uses Oomm, with work
  items left at different stages on their own branches. A live copy is at
  [hemsingh81/oomm-demo](https://github.com/hemsingh81/oomm-demo). See [demo/README.md](demo/README.md).

**Upgrade notes:** the upgrade adds the dashboard jobs to `.github/workflows/oomm.yml`. If you changed
that file, check the diff keeps your changes. Publishing to Pages stays off until you turn it on.
Signed approvals are off until you turn them on.

## v1.2.3 (2026-12-06)

- **`oomm.sh migrate` brings in work from another framework.** Spec Kit and Kiro specs become work items
  with their documents in place, BMAD's PRD and stories become an initiative with its features, and rule
  files from Cursor, Windsurf, Cline, Kiro, Spec Kit and Aider are copied into
  `docs/engineering/imported/`. Nothing is approved on import: each item starts at its first phase.
  `oomm-init` offers it when it finds such files. See
  [Coming from another framework](SETUP.md#coming-from-another-framework).

**Upgrade notes:** nothing to do.

## v1.2.2 (2026-12-06)

- **More stacks are detected on first use.** Flutter and Dart (`pubspec.yaml`), Swift packages
  (`Package.swift`), Xcode projects and workspaces (the scheme is guessed from the project's name; iOS apps
  also need `-destination`), and C and C++ with CMake (`CMakeLists.txt`).
- **.NET projects with only a `.csproj` are detected.** Detection needed a `.sln` file too.
- **Fewer false results from large inputs.** Several checks piped text into `grep -q`, which stops reading at
  the first match; under `pipefail` the writer's broken pipe could turn a match into a failure. On macOS this
  made `tools sync` occasionally delete a generated file it meant to keep, and could make the pre-commit hook
  refuse a valid retier or the prompt hook miss a match in a long prompt. These checks now read from a
  here-string instead of a pipe.
- **USE-CASES.md** says which kinds of project Oomm fits (web, ecommerce, banking, mobile, desktop, games
  and more) and which preset suits each.

## v1.2.1 (2026-12-06)

- **Installing into a folder reached through a symlink works.** The installer refused it with "give the
  repository's top-level folder", because it compared the path as typed with the one git resolves. On macOS
  that hit every temporary folder (`mktemp -d` gives `/var/folders/…`, really `/private/var/folders/…`). It
  now compares the resolved paths.
- **A release whose npm step failed can be re-run.** The release workflow leaves an existing GitHub release
  as it is, and says what to do when npm refuses a publish. (v1.2.0 reached GitHub but not npm this way.)

**Upgrade notes:** nothing to do.

## v1.2.0 (2026-12-06)

- **Changing the tier can't skip approvals any more.** Before, editing `tier:` in `work.md` (say feature to
  trivial) removed the gates and passed every check. Now:
  - `oomm.sh retier <id> <tier> --quote "<words>"` is the only way to change it. The item restarts at the
    new tier's first phase with no approvals; a tier that drops gates needs someone who may approve the
    first one (`--by`), and with `approvals_via_pr` only a `/oomm retier <tier>` pull request comment.
  - The tool hooks refuse a hand edit of `tier`, the pre-commit hook refuses one without the log row
    `retier` writes, and the pull request check compares the tier with the item's first commit.
  - A second, lighter work item on the same branch no longer opens code that another item there is still
    waiting on approvals for.
- **With `approvals_via_pr`, an expedited hotfix merges only once confirmed:** an approver comments
  `/oomm confirm-expedite` on the pull request, and a confirmation counts only with that comment. Before,
  anyone at a keyboard could expedite and merge with no approval at all.
- **Downloads are checked.** Each release now publishes its archive with a `SHA256SUMS` file and a GitHub
  build attestation. The one-line install and `oomm.sh upgrade` install a release only if its archive matches
  `SHA256SUMS`; `OOMM_REQUIRE_ATTESTATION=1` also checks the attestation with `gh`. The archive is saved to a
  file and checked before anything is unpacked, so a broken download can't leave a half-unpacked release.
  [Installing with verification](SETUP.md#installing-with-verification) shows how to check everything by hand.
- **Code merges only after its release is approved.** The pull request check used to note an unapproved
  release and pass. Now a pull request that changes code fails until each of its work items with a release
  gate has the release approved, and fails if code changed in a commit after that approval (the code freeze,
  enforced even past `--no-verify`).
- **An edited comment isn't an approval.** With `approvals_via_pr`, the pull request check used to read each
  `/oomm` comment as it reads now, and credit it to its author. Owners and maintainers can edit anyone's
  comment, so one of them could turn someone else's comment into an approval. Now a comment counts only if
  nobody but its author edited it (the check asks GitHub's GraphQL API who edited each comment).
- **Approvals recorded for someone else are visible.** `approve`, `confirm-expedite` and `retier` refuse
  `--by` someone other than you without `--via "<where they said it>"`. Without `approvals_via_pr`, the pull
  request check compares each new approval's approver with whoever committed it: a match passes; a
  relayed one with `--via` passes and is listed under *Approvals recorded by someone else*; one with
  neither is refused; and one recorded "via pull request N" needs that person's `/oomm` comment there.
  Git authorship can still be set to anything, so `approvals_via_pr` remains the only proof.
- **GitHub Actions run on Node 24.** The installed workflow (`.github/workflows/oomm.yml`) uses
  `actions/checkout@v5`, so GitHub's Node 20 deprecation warning goes away. Self-hosted runners need
  version 2.327.1 or newer.

**Upgrade notes:**
- Open pull requests whose work items haven't reached an approved release now fail the check. Finish the
  stages and approve the release, or, if your team merges before releasing, switch the release gate off
  with `oomm-init stages`.
- A work item whose tier was already changed by hand on an open pull request now fails the check: run
  `oomm.sh retier` with an approver, or put the tier back.
- `approve --by` someone else now needs `--via`. A hand-written approval on an open pull request that names
  someone other than its committer, with no `via`, now fails the check: record it again with
  `oomm.sh reset` and `oomm.sh approve --by … --via …`.
- Releases from before checksums were published (v1.1.1 and older) now install only with
  `OOMM_ALLOW_UNVERIFIED=1`.

## v1.1.1 (2026-12-04)

- **`npx oomm-ai-kit`:** Oomm is an npm package too. `npx oomm-ai-kit` installs into the current folder, `npx oomm-ai-kit
  --tools claude` picks tools, `npx oomm-ai-kit@<version>` pins one. The curl command and `oomm.sh upgrade` work
  as before.
- Fixes found by running real Claude Code sessions against a sandbox repository on GitHub:
  - The shell guard no longer blocks a write into `docs/` when the path is a variable set earlier in the
    same command (`d=docs/work/X; cat > $d/a.md`), or a docs-only `git commit` whose message spans lines.
    A comment containing an apostrophe can't hide a later command.
  - The git pre-commit hook now refuses an approval added by hand: one without the `log.md` row that
    `oomm.sh approve` writes, and, with `approvals_via_pr`, any approval committed from a clone. Before,
    only the pull request check caught it.
  - With `approvals_via_pr`, every prompt now tells the assistant that approvals come only from pull
    request comments.
  - A subagent's report back to the assistant is no longer read as a request (it was once taken for an
    approval).
  - The document templates' unused "Approved by" line now says where approvals are recorded.

**Upgrade notes:** nothing to do.

## v1.1.0 (2026-12-04)

- **The whole process on one page:** `oomm.sh process` prints each kind of work's stages, who usually does
  and who approves each stage (by role and name), the team and their roles, where each kind of document
  goes, branches, environments and the tracker.
- **Your own document types:** the knowledge base's types and folders (ADR, known issue, improvement,
  flow, feature, API, runbook) are now `knowledge.types` in `.oomm/config.json`. Add a type (an RFC, a
  postmortem…) or move one to another folder; `kb new` and `index` follow it, and `validate` checks it.
- **Four eyes:** with `process.require_distinct_approver`, nobody who changed a stage's document may approve
  it, in `approve` and in the pull request check. On in the Strict preset, with `approvals_via_pr`.
- **A warning for large trivial changes** on the pull request (`process.trivial_max_lines`, default 50).
- **Your own additions to skills** in `.oomm/custom/<skill>.md`, which upgrades never touch.
- **Upgrades refuse to downgrade** a project whose settings come from a newer Oomm.
- A test proves a pull request can't switch off its own gates: the check uses the default branch's rules.
- **Several roles per person** is now tested and documented: a member with `"roles": ["qa", "developer"]`
  may approve as either role, and isn't handed off at a stage either role owns.

**Upgrade notes:** nothing to do. The upgrade adds `knowledge.types`, with the usual types, to your
`config.json`. The new `process` settings default to off (`require_distinct_approver`) or 50
(`trivial_max_lines`) when absent.

## v1.0.0 (2026-12-04)

The first release.

- One lifecycle for every AI coding tool (Claude Code, GitHub Copilot, Cursor, Codex, Gemini CLI,
  Antigravity, Devin/Windsurf, Kiro, and any tool that reads `AGENTS.md`), with tiers for initiatives,
  features, bugs, hotfixes, tech work, spikes, tests and trivial changes.
- Approval gates recorded with the approver's own words, from a terminal or a `/oomm approve` comment on a
  pull request. With `approvals_via_pr`, the approver must have commented on the pull request themselves.
- Enforcement in every tool's hooks, a git pre-commit hook and a pull request check. Dependabot and
  Renovate are the only bots skipped, and `process.ci_skip_bots` changes that list.
- `oomm-status`, a daily *work needing attention* issue, the knowledge base with drift and staleness checks,
  and Jira, GitHub Issues and Azure Boards integration. The tracker warns when its URL isn't https.
- Install with one command, check for updates with `oomm.sh doctor`, and upgrade with `oomm.sh upgrade`.
- *The PG Story* in `guide/`: how a team works with Oomm, in 14 chapters.
