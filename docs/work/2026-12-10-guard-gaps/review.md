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

## Round 3
Check of the round 2 fixes; see below.
