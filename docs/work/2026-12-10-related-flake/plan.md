# Plan: related speed test fails now and then with could not parse HEAD

## Root cause (proven)
After every commit, git 2.5x runs `git maintenance run --auto --detach`. With the `geometric` strategy (the
default in git 2.54), that becomes a background `git repack -d --geometric=2 --write-midx` once 100 loose
objects build up. The speed setup writes about 10 objects per commit, so after roughly 190 commits every
commit starts a background repack. On a busy machine several repacks from separate maintenance runs overlap,
with each other (one with `--cruft`) and with the test's own `git add` / `git commit`. `repack -d` deletes
packs that the others still use, so the HEAD commit's tree disappears, and every later commit fails with
`could not parse HEAD`.

The investigator's trace2 timeline shows this directly: three geometric repacks and one cruft repack running
at once, `unable to add cruft objects`, and then `git commit -qm S-195` exiting 128.

The fixtures are open to it because `tests/lib.sh:13` sets `GIT_CONFIG_GLOBAL=/dev/null` and
`GIT_CONFIG_NOSYSTEM=1`, so nothing turns auto maintenance off.

Nothing in `template/` causes it. The engine's only background command is the prompt hook's refresh
(`template/.oomm/hooks/prompt-context.sh:64`), and these tests never run that hook.

## Change (tests only)
- **`tests/lib.sh:13`**, next to `GIT_CONFIG_GLOBAL`, add:
  ```bash
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=maintenance.auto GIT_CONFIG_VALUE_0=false
  ```
  with a short comment saying why. Through the environment it covers every repository the suites create or
  clone (e2e, install, init, demo, ci, related), not only those made by `new_repo`.
- **The engine's own setting still works:** `template/.oomm/lib.sh:7-9` adds `core.quotePath` after any
  `GIT_CONFIG_*` entries already set, so it lands in slot 1.
- **No change to `template/`.** Users' repositories keep git's normal behaviour, and the race needs hundreds
  of scripted commits in a row.

## Security
None. Only the test environment changes.

## Rollout and rollback
Tests only, no release note for users. To roll back, revert the one line.

## Knowledge base impact
- Known issue → `fixed`, with the cause.
- `docs/quality/test-strategy.md`: one line saying that the suites turn off git's auto maintenance.
- CHANGELOG Unreleased: one line under the tests.

## Tests
- **Regression check** in `tests/related.sh`: `git config maintenance.auto` prints `false` in the fixture.
  It's cheap, but only a guard.
- **Proof:**
  - 8 parallel runs of `bash tests/related.sh`, before and after the change, twice.
  - The forced repro (`maintenance.geometric-repack.auto=-1`) in 6 parallel runs: before, git errors;
    after, 0 errors and 37/37.
- **Full suite** (`bash tests/run-all.sh`): no other suite changes behaviour.
