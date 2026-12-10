---
id: 2026-12-10-shell-guard-cost-of-many-plain-targets-is-unbounde
title: Shell guard: cost of many plain targets is unbounded
type: performance         # tech-debt | idea | performance | security | ux | process
priority: low             # high | medium | low
status: proposed          # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-10
work_item:
sources: [template/.oomm/hooks/guard-bash.sh]
---

# Improvement: Shell guard: cost of many plain targets is unbounded

## Problem or opportunity
`template/.oomm/hooks/guard-bash.sh` primes its caches (`prime_paths`: one `git check-ignore` and one grep
per path rule) only for a brace list's words. Every plain target is judged on its own, with its own
`check-ignore` and `edit_allowed` subshells, so the cost grows with the number of targets: 100 plain targets
take about 9 s under a test-tier item, and about 330 would pass a 30 s hook timeout (the same on `main`).
Found in review round 4 of `docs/work/2026-12-10-guard-gaps/`.

## Proposal
Collect every target's normalised path first and prime them all with one `prime_paths` call, so plain
targets share the caches the brace lists use; add an e2e timing case (for example 200 plain targets in
under 5 s).

## Value and cost
Keeps long generated commands (rm of many files) under the hook timeout; a small change in the main loop
plus one test.
