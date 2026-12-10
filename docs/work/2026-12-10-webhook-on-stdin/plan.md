# Plan: Slack and Teams webhook address is passed on the curl command line

## Root cause
`template/.oomm/notify.sh:80` passes `"$url"` to curl as an argument.

## Change
1. `notify.sh`: escape `\` and `"` in the address (as `tracker.sh:140` does for the token) and send it as
   `url = "<address>"` on standard input with `curl -K -`. The JSON payload (no secret) stays in `--data`.
   No other behaviour changes.
2. `tests/reports.sh`: the stand-in curl reads the `-K -` config from standard input to record the
   address, and also records every argument it got. New check: no webhook address appears in curl's
   arguments. The existing checks (both posted, Slack mentions, Teams card, failure is a warning) must
   still pass.

## Security
Closes the exposure. The address still passes through a pipe inside the same process tree, which other
users can't read. Escaping keeps a `"` in a malformed address from breaking the config.

## Rollout and rollback
Ships in the next version; revert the merge to roll back.

## Knowledge base impact
- The known issue is marked fixed, with this work item.
- CHANGELOG Unreleased: one line.
- `docs/architecture/overview.md` only names `notify.sh`: no change. `docs/quality/test-strategy.md`: the reports test count, if it cites one.

## Tests
- Before the fix, the new "address not in arguments" check fails; after, it passes.
- `tests/reports.sh` and the full suite pass on bash 3.2; CI adds bash 5.
