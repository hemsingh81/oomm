# Requirement: Slack and Teams webhook address is passed on the curl command line

Known issue: `docs/known-issues/2026-12-09-slack-and-teams-webhook-address-is-passed-on-the-c.md`.

## The bug
`oomm.sh notify` posts each Slack or Teams message with
`curl … --data "$payload" "$url"` (`template/.oomm/notify.sh:80`). The webhook address is the secret,
and as a command-line argument it can be read by anyone who can list processes on the machine or CI
runner while curl runs (`ps -ef`).

## Reproduce
Set `OOMM_SLACK_WEBHOOK`, run `bash .oomm/oomm.sh notify test`, and list processes while it posts: the
address is in curl's arguments. In `tests/reports.sh`, the stand-in curl receives the address as its last
argument.

## Expected
The webhook address never appears in any process's arguments. curl reads it from standard input
(`curl -K -` with `url = "…"`), as the tracker already does for its token (`tracker.sh:143`). Everything
else is unchanged: the same messages, the same "posted" and "couldn't post (HTTP …)" output.
