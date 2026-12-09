# Review: Clean-up

Reviewer: the `reviewer` subagent (independent), against `main`, on 2026-12-09.

**Verdict: approve.** No blockers. One should-fix and three nits, all fixed.

## Checked
- Root and template `AGENTS.md`: the process blocks are still identical.
- `demo/make-demo.sh`: the awk replaces only the lines inside the project markers, the same format as
  `oomm-init`.
- The new `tests/demo.sh` check fails without the awk.
- The pruned register entries were all done or fixed. The only links left to them are in `docs/work/`
  history. The behaviour they describe is still documented in `SETUP.md` and `.oomm/PROCESS.md`.
- The CHANGELOG note on 1.2.7 matches the tags.
- Results: `tests/demo.sh` 14/0; `oomm.sh drift main` reports no drift; `oomm.sh check` reports the
  records consistent.

## Findings
| # | Severity | Finding | Resolution |
|---|----------|---------|------------|
| 1 | should-fix | SETUP.md's list of `oomm-init` parts left out `models`. | Fixed: `oomm-init models` added. |
| 2 | nit | The root `.oomm/install.sh` still had the old `v1.2.3` example. | Fixed: copied from `install.sh`, so the two are identical again. |
| 3 | nit | The guide's sample output pinned `v1.2.8`, which goes stale with every release. | Fixed: now `vX.Y.Z`. |
| 4 | nit | The register READMEs say to keep closed entries, but this change prunes them. | Fixed: both READMEs in this repository now say closed entries are removed once released. The product's wording is unchanged. |
