---
id: 2026-12-10-reject-newlines-in-secrets-written-to-curl-k-confi
title: Reject newlines in secrets written to curl -K config
type: tech-debt           # tech-debt | idea | performance | security | ux | process
priority: medium          # high | medium | low
status: proposed          # proposed | accepted | in-progress | done | rejected
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-10
work_item:
sources:
---

# Improvement: Reject newlines in secrets written to curl -K config

## Problem or opportunity
`notify.sh:80-83` and `tracker.sh:140-147` write a secret (webhook address, tracker token) into a
`curl -K -` config line, escaping only `\` and `"`. A value with a newline (a bad paste) would make curl
read the rest as another config line. The values come only from the owner's environment or repository
secrets, so the risk is low (found in review of `docs/work/2026-12-10-webhook-on-stdin/`).

## Proposal
Refuse (with a clear message) or strip `\r` and `\n` in both scripts before writing the config line; add a
test for each.

## Value and cost
Closes a config-injection edge case; a few lines and two tests.
