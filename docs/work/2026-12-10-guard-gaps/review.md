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

## Round 2
Check of the round 1 fixes; see below.
