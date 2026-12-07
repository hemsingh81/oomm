---
id: routing-misreads
title: The prompt hook misreads questions with "fix" and subagent reports
type: ux
priority: medium
status: proposed
owner: Hem Singh
created: 2026-12-08
work_item: docs/work/2026-12-07-related-context/
sources: template/.oomm/lib.sh, template/.oomm/evals/
---

# Improvement: The prompt hook misreads questions with "fix" and subagent reports

## Problem or opportunity
Found while dogfooding: "First tell me what we are trying to fix exactly?" was routed as a defect, and a
reviewer subagent's report (relayed into the conversation) was routed as an approval. Nothing wrong was
recorded (approvals need the person's words), but the hints were misleading.

## Proposal
Prefer the question route when a prompt ends in "?" or starts with what/why/how; don't treat text that
arrives as a subagent hand-back as an approval. Add both as routing evals first.

## Value and cost
Small: routing rules plus evals; fewer wrong hints, fewer tokens spent correcting course.
