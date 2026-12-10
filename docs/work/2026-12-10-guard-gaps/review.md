# Review: Shell guard misses the clobber redirect, home and symlinked paths, and work items replaced through folders

Base `main` (`origin/main`, merged into the branch).

## Round 1: changes required
Checked: e2e 337/0 (bash 3.2); the branch's e2e against main's template fails exactly the 45 new cases;
every requirement row behaves as expected; performance within the plan (large globs +130–180 ms).

| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | blocking | `is_rev` reads glob characters as a ref pattern: with any remote branch, `git checkout *` / `src*` count as a branch and are allowed, and at implement `git checkout *` undoes an uncommitted `work.md` | Fixed (round 1 fixes, test-first) |
| 2 | should-fix | `git restore --staged` (index only) judged as a worktree restore: new wrong block, false message | Fixed (round 1 fixes, test-first) |
| 3 | should-fix | A brace list (`{plan,requirement}.md`) refused as a possible `work.md` | Fixed (round 1 fixes, test-first) |
| 4 | should-fix | `wor\k.md`, `work.md""`, `work.md''`, `$'work.md'` reach `work.md` in every phase (also on main) | Fixed (round 1 fixes, test-first) |
| 5 | should-fix | Copying or moving a folder into `docs/work/` creates an item (also on main) | Fixed (round 1 fixes, test-first) |
| 6 | nit | `test-strategy.md` cites a `qa.md` not yet written | QA |
| 7 | nit | CHANGELOG and known issue don't list `exec >&"$fd"` and findings 2–5 | Fixed (round 1 fixes, test-first) |

Round 1 fixes: 28 new e2e cases (19 failed before the fix, 9 guard cases kept), e2e 365/0 on bash 3.2.
`is_rev` rejects glob and masked operands; `git restore --staged` without `--worktree` writes no file;
brace lists expanded exactly (64-word cap); `emit` normalises `\X`, `''`, `""`, and `$'…'`; a folder copied,
moved or linked into `docs/work/` is refused in every phase. New wrong blocks listed in the CHANGELOG.

## Round 2: changes required
Round 1 fixes confirmed (globs with remote refs, `--staged`, braces, spellings, folders into `docs/work`),
e2e 365/0, apart from:

| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | blocking | `git restore -SW .` (no source) restores from HEAD, but the guard diffs worktree vs index, so an already-staged `work.md` is reset; `--sou=HEAD` prefix not parsed | Fixed (round 2 fixes) |
| 2 | should-fix | `--wo`/`--worktr` prefixes read as index-only: paths dropped (regression from round 1) | Fixed (round 2 fixes) |
| 3 | should-fix | `cp -R /tmp/evil docs/work/G-9/` (trailing `/`, new folder) creates an item | Fixed (round 2 fixes) |
| 4 | should-fix | `$"work.md"` reaches `work.md` (also on main) | Fixed (round 2 fixes) |
| 5 | nit | Brace cap counts intermediate words; `{..}{..}` fallback becomes `**`; `${x}` inside a list | Fixed (round 2 fixes) |
| 6 | nit | CHANGELOG: `$'…'` outside the repository and escaped globs are new wrong blocks | Fixed (round 2 fixes) |
| 7 | nit | Handoff out of date | Done |

Round 2 fixes: 13 new e2e cases, all failed before the fix; e2e 378/0 on bash 3.2. `restore -SW` with no
source judges against HEAD, and with any source both worktree and index differences count; `--so*`,
`--st*`, `--w*` prefixes; a missing `dest/` is judged as the folder itself; `$"…"` read as `"…"`; brace cap
counts finished words; `${…}` inside a list counts as `*`. Cost: a 64-word brace list takes about 1.5 s
to judge (each word judged in full); single targets stay within +20 ms.

## Round 3: approve (one should-fix taken before QA)
All round 2 fixes confirmed (restore -SW/-WS/prefixes against a staged `work.md`, `--so*` sources,
missing `dest/` forms, `$"…"` forms, 64/128-word brace lists, combined `check-ignore`, two-diff
`judge_folder`); e2e 378/0 twice; single-target cost no worse than main.

| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | Brace-list cost unbounded per command (64-word cap per target, full `judge` per word): ten lists take 12 s, ~25 pass the 30 s hook timeout of other tools, and a timed-out hook doesn't block | Fixed (round 3 fixes) |
| 2 | nit | `[ -d "$dest" ]` tests `~/…` before expansion: `cp -R x ~/repo/docs/work/F-1/` wrongly refused | Fixed (round 3 fixes) |
| 3 | nit | Pre-existing on main: `--pathspec-from-file` names no path; ignore shortcut passes a tracked file matching an ignore rule | Known issue (still open) |
| 4 | nit | e2e uses `/tmp/evil`, host-dependent | Fixed (round 3 fixes) |

Round 3 fixes: one 64-word brace budget per command; per-word judging cached (folders resolved once,
one `check-ignore --stdin` per list, `edit_allowed` answer reused across paths matching the same rules);
`~`/`$HOME` expanded before the into-folder test; e2e uses `$W/evil`. e2e 383/0 (2 of 5 new cases failed
first; 3 are guards that already passed); full suite passed on bash 3.2. Ten lists + `work.md`: 11.96 s →
0.55 s; one 64-word list 1.50 → 0.36 s; single targets equal to or faster than main.

## Round 4: approve (should-fixes taken before QA)
No cache gives a wrong answer: `edit_allowed` depends on the path only through `normpath`, `../`,
`EXEMPT_REGEX` and the tiers' path rules, all primed; `check-ignore` failure falls back per path;
`glob_list` restores shell options; `is_workmd` matches the old grep. e2e 383/0.

| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | Past the budget the literal braced word is judged, not the `*` form: under a test item `tee … src/{a.js,x/tests/y}` writes code (also on main at every size) | Fixed (round 4 fixes) |
| 2 | should-fix | Unicode case folding on APFS: `worK.md` with U+212A reaches `work.md` (also on main) | Fixed (round 4 fixes) |
| 3 | should-fix | A U+0001 byte splits the parser's records and hides a redirect (also on main) | Fixed (round 4 fixes) |
| 4 | nit | Cost of plain targets unbounded (100 targets ≈ 9 s; also on main) | Improvement entry |

Round 4 fixes: an unexpanded brace word is also judged in its `*` form; existing paths that `-ef` an
item's `work.md` or `docs`/`docs/work`/an item folder are refused (Unicode case folding); a command with a
U+0001 byte counts as any file and is still checked. 7 new e2e cases, all failed first; e2e 391/0.
Improvement logged for the cost of many plain targets. Still open: a new `worK.md` (Kelvin) in an item
folder without a `work.md` can't be recognised before the file exists.

## Round 5: approve
Round 4 fixes confirmed on APFS (`*` form of unexpanded lists, Kelvin spellings of existing paths, the
U+0001 byte); no common docs or test command newly refused; e2e 391/0.

| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | Kelvin `worK.md` before the file exists recorded only here, not in the known issue | Known issue item 16 |
| 2 | nit | A raw U+0001 in a heredoc or quoted text now blocks where code isn't allowed | Known issue item 17 |
| 3 | nit | U+0001 counts as any file, not a possible `work.md` (also before) | Known issue item 17 |
| 4 | nit | `..` inside an unexpanded brace list (also on `main`) | Known issue item 18 |
| 5 | nit | Flow page line references `:24-27`, `:79` off | Fixed (`:21-24`, `:80`) |
| 6 | nit | Kelvin e2e cases counted as passes when skipped | Noted in `test-strategy.md` |

No code changed after this round until CI shellcheck failed (round 6).

## Round 6: approve (after CI shellcheck)
After the release approval, CI on Ubuntu (shellcheck 0.11.0, not installed on this machine) failed with six warnings in
`guard-bash.sh`. All six were false positives. The item was reset to implement, and `# shellcheck disable=…  # why`
comments were added (140fab4). Only comments changed.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| 1 | blocking | Two SC2088 directives sat before a case branch, which ShellCheck rejects (SC1124) | Fixed: moved before the `case` (5e75364) |
| 2 | nit | Handoff placeholder and commit names | Fixed |

Re-check of `git diff HEAD~2 -- template/`: approve. `bash -n` passes, and e2e passes (391/0). CI decides the lint.
