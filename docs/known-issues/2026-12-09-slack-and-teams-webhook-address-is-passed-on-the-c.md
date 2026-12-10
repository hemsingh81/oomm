---
id: 2026-12-09-slack-and-teams-webhook-address-is-passed-on-the-c
title: Slack and Teams webhook address is passed on the curl command line
severity: medium
status: fixed
owner: Hem Singh <hemsingh81@gmail.com>
created: 2026-12-09
found_in: v1.2.8
work_item: docs/work/2026-12-10-webhook-on-stdin/
sources: template/.oomm/notify.sh
---

# Known issue: Slack and Teams webhook address is passed on the curl command line

## What happens
`oomm.sh notify` sends each Slack or Teams post with `curl … "$url"`
(`template/.oomm/notify.sh:80`), so the webhook address is a command-line argument. Anyone who can list
processes on the machine or CI runner while it runs can read it, and the address is the secret.

## Who is affected, and how badly
Teams that turned on notifications and run them on a shared machine or runner. Someone who gets the
address can post to the channel. It doesn't expose code or other data.

## How to reproduce
Configure a webhook, run `bash .oomm/oomm.sh notify`, and run `ps -ef | grep curl` while it's posting.

## Workaround
Run notifications only on machines and runners you don't share, and rotate the webhook if it may have
been seen.

## Cause (if known)
`curl` gets the URL as an argument. The tracker already avoids this: it sends its token on
standard input (`curl -K -`, `template/.oomm/tracker.sh:143`). The fix is to send the URL the same way
(`url = "…"` in a `-K -` config).

## Fix
Fixed by `docs/work/2026-12-10-webhook-on-stdin/`. `notify.sh` gives curl the address on standard input
(`curl -K -` with `url = "…"`), so it never appears in a process's arguments. `tests/reports.sh` checks
that the stand-in curl never receives it as an argument.
