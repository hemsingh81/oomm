# Requirement: Related context for a work item

## Request
From the roadmap review (2026-12-07): when an assistant starts or continues a work item, show it the
knowledge it should know about - ADRs, known issues, improvement ideas, other docs pages and past work
items that touched the same code - without reading all of `docs/` (which costs tokens and time).

## Who it is for
- The AI assistant, at the start of plan, implement and review.
- A person picking up an item, or reviewing one ("what else touched this?").

## Goal
A short, ranked list of the few pages and past items that matter for this work item's files, so the
assistant reads 3-5 relevant pages instead of skimming the whole knowledge base.

## What exists today
- Knowledge-base pages list the code they describe in `sources:` front matter; `oomm.sh drift` uses it.
- Past work items live in `docs/work/<id>/`; their code changes are the commits that also changed
  that folder (one squash commit per pull request, or the branch's commits).
- `oomm-intake` step 3 says "skim LEARNINGS, known-issues, improvements, related ADRs" - by hand.

## Constraints
- bash 3.2 and jq only, like the rest of the engine. Read-only: it changes nothing.
- Fast enough to run at the start of every phase (target under 2 s on a repo with 200 work items).
