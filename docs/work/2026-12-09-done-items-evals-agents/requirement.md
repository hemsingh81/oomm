# Requirement: Done items in the commit hook, evals independent of tiers, shorter AGENTS.md

Three changes for 1.2.8, done together at Hem's request ("do 2 and 3 together as 1.2.8", "include
AGENTS.md trim also in this plan").

## 1. Bug: a finished work item blocks its own code
**Seen on:** PRs 20–23 of this repository.

**Steps to reproduce:**
1. On a branch with a `bug` item, write the code. Don't commit it yet.
2. Approve the release, which closes the item (phase `done`).
3. `git commit` the code.

**Expected:** a clear message saying what to do. The code was approved, so the message should say to
commit before approving, or reopen the item.

**Actual:** `No active work item for branch '…'. Find or start one first (oomm-intake…)`. That is wrong
advice: the branch has an item, it's done, and starting a new item would be the wrong fix.

**Also seen:** on any tier without a release gate (`trivial`, `test`), a PR whose item is done always
fails `pr-status` with "Code changed without the approvals" (PR 21 test, PR 23 trivial). The only way
round it is to merge before the last `advance`, which the process never tells anyone. This was decided
in item 2026-12-08-pr-check-done-items ("no later approval guards them"). The plan reopens that decision.

## 2. Routing evals depend on the project's enabled tiers
`docs/improvements/routing-evals-enabled-tiers.md`: run in a project that turned off the initiative
tier, 9 of 165 evals fail. The fixture item I-3 can't be created, so the failures say nothing about
routing.

## 3. AGENTS.md is long
`template/AGENTS.md` is 288 lines and about 3,500 words, roughly 5,000 tokens. Every assistant loads
it on every request, in every tool. A lot of it is reference material that only some phases need:
- the role examples;
- the tracker;
- the after-merge mechanics;
- expedite;
- which hook files enforce what in each tool.

**Goal:** cut what every request pays for by about 40%, and lose no rule that applies to every request.

## Out of scope
- Publishing (the tag and npm). The version bump goes in a separate release PR after this one.
- Changing what the edit hooks allow while an item is done: an assistant still may not edit code under
  a finished item.
