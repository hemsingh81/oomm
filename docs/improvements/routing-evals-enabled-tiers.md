---
id: routing-evals-enabled-tiers
title: Routing evals depend on the project's enabled tiers
type: tech-debt           # tech-debt | idea | performance | security | ux | process
priority: low             # high | medium | low
status: done              # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
work_item: docs/work/2026-12-09-done-items-evals-agents/
sources: template/.oomm/evals/run-routing-evals.sh
---

# Improvement: Routing evals depend on the project's enabled tiers

## Problem or opportunity
`run-routing-evals.sh` copies the project's `.oomm/` (its `config.json` included) into a scratch
repository and creates fixture items, one of them an `initiative` (I-3). A project that turned the
initiative tier off (this repository's root config does) can't create I-3, so 9 evals that expect I-3
fail: run at this repository's root, 156 pass and 9 fail, both on 1.2.6 and 1.2.7. Under `template/`
all 165 pass. The routing itself is fine; the fixture isn't.

## Proposal
Have the eval runner use the default config shipped with Oomm (or force every tier on in its scratch
copy) instead of the project's, so the evals test the router, not the project's settings. Add a
`tests/` case that runs the evals with a config whose initiative tier is off.

## Value and cost
Small (a few lines in the runner and one test). Avoids a false alarm for any team that runs the evals
after turning tiers off.

## Outcome
Done in docs/work/2026-12-09-done-items-evals-agents/ (1.2.8): the runner sets the feature, bug and
initiative tiers to Oomm's default phases in its scratch copy. With this repository's config (initiative
off), 165 of 165 pass (was 156). `tests/run-all.sh` also runs them with the initiative tier removed and
the feature tier trimmed.
