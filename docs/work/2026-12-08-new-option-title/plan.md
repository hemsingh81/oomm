# Plan: oomm.sh new takes an option as the title

## Root cause
`cmd_new` (`template/.oomm/oomm.sh:82`) takes id, tier and title positionally, with no check that they
aren't options.

## Approach
In `cmd_new`, refuse an id, tier or title starting with `--` with the existing `no_flag` ("looks like an
option, not a value this command takes. Run: oomm.sh new --help"). Nothing is created.

## Tests
tests/e2e.sh: `new X-9 bug --parent F-1` refused and `docs/work/X-9` not created; a title starting with a
single `-` ("-5% faster checkout") still works.

## Knowledge base impact
CHANGELOG Unreleased ("Options are not notes" entry); the improvement page's "not done" list.

## Rollout and rollback
Ships in 1.2.7; revert to roll back.
