# Plan: Related context for a work item

## Context
Spec approved 2026-12-07. Pages already declare their code in `sources:` (used by `drift`); past work
items' code is the commits that also changed their `docs/work/<id>/` folder.

## Approach
A new engine file `template/.oomm/related.sh`, sourced lazily like `reports.sh`
(`related) . related.sh; cmd_related "$@"`), so the hooks don't load it.

1. **Target files** (`related_files <id>`), one path per line, sorted, without `docs/`:
   - on the item's branch: `git diff --name-only <merge-base with default>`, `git diff --name-only HEAD`
     and untracked files (as `drift` does);
   - otherwise: the files of the commits that touched `docs/work/<id>/` (from step 3's map);
   - back-ticked paths in `plan.md` and `implementation-plan.md` that exist (`grep -o '`[^`]*`'`);
   - `--files` arguments.
2. **Pages:** for each `kb_pages` file with `sources:`, count target files that equal a source or start
   with it (same rule as `drift`). Kind = first folder under `docs/`; title = `title:` or the first `# `
   heading; `status:` if present.
3. **Past items, one git call:** `git log --name-only --format='@%H %ct' <default> HEAD` gives every
   commit with its files. An awk pass gives each commit's work-item ids (`docs/work/<id>/...`) and code
   files, and prints `id<TAB>file<TAB>time` pairs. That map gives target files for a merged item
   (step 1) and the overlap of every other item, newest time per item for the tie-break. Only items
   in this checkout's `docs/work/` are shown (tier, phase, title from `work.md`; `retro`/`plan` if the
   files exist). Commits naming several items count for each.
4. **Rank and print:** sort by shared count desc, then time desc; `--limit N` (default 5) per group with
   "+N more". Text: one line each, at most 2 shared files. `--json`: `{id, files, pages[], items[]}`
   built with `jq -n`.

### Alternatives considered
- Per-item `git log -- docs/work/<id>` (one call per item): simpler, but 200 git calls ≈ 3-4 s. Rejected
  for the single pass.
- Text similarity on titles: noisy, out of scope by the spec.
- Including items on other branches: their files are unpushed diffs and need a fetch; later, if asked.

## Decisions (ADRs)
None needed: follows the `reports.sh` pattern (lazy engine file, read-only, jq for JSON).

## Interfaces and contracts
`oomm.sh related <id> [--files <path>...] [--limit N] [--json]`; exit 0 (also when nothing is found),
1 for an unknown id or bad option. JSON: `files: [str]`, `pages: [{path, kind, title, status, shared:
[str]}]`, `items: [{id, tier, phase, title, has: [str], shared: [str]}]`, `more: {pages, items}`.

## Data and migrations
None.

## Security and privacy
Read-only; paths are quoted; no network.

## Observability
n/a.

## Performance and reliability
One `git log` over history and one awk pass; measured in the test on a generated repo with 200 items
and 100 pages, target under 2 s. A missing default branch falls back to `HEAD` only.

## Rollout and rollback
Ships in the next release; new command only. Rollback: remove the dispatch line.

## Cost
About 150 lines of bash and awk, a test suite, and edits to four skills, `AGENTS.md` and SETUP.

## Risks
- Large histories: `git log --name-only` is linear; acceptable for the target.
- Rename-heavy repos: renamed files won't match old paths (known limit, noted in SETUP).

## Knowledge base impact
- SETUP.md: Daily use row and a short section; CHANGELOG Unreleased.
- `template/AGENTS.md`: one line in the commands list.
- Skills: `oomm-intake` step 3, `oomm-plan` step 1, `oomm-implement` start, `oomm-review` phase mode:
  "run `oomm.sh related <id>` and read what it lists".

## Also in this change
- `tests/reports.sh` "log row: UTC timestamp" called `oomm.sh waiting` (the command is `wait`), so it
  passed on the fixture's last row instead of a new one. Use `wait` and check the row's note.

## Follow-ups (out of scope)
- Items on other branches; contract-file drift (roadmap item); the `--flag`-as-note fix
  (`docs/improvements/engine-flags-as-notes.md`).

## Approval
Recorded by `oomm.sh approve`, not here.
