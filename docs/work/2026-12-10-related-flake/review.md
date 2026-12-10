# Review: related speed test fails now and then with could not parse HEAD

## Round 1: approve
Independent `reviewer` subagent, 2026-12-10, at c44006f against `main`.

**What it checked:**
- **Correctness:** the setting reaches every suite through the environment, and the engine's `core.quotePath`
  still lands in slot 1 (`template/.oomm/lib.sh:7-9`). `template/` is unchanged.
- **Proof in a throwaway repo:** with the setting, a commit starts `git maintenance` 0 times instead of 1
  (trace2). `git config --show-scope maintenance.auto` prints `command false`.
- **Tests:** `bash tests/related.sh` gave `related: PASS=38 FAIL=0`.
- **Docs:** `oomm.sh drift main` reports no drift.

| # | Severity | Finding | Outcome |
|---|----------|---------|---------|
| 1 | should-fix | `docs/engineering/standards.md:64,66,68` still cite the old `tests/lib.sh` lines | Fixed: `:23-34`, `:28`, `:21`; every `tests/lib.sh:` reference in `docs/` checked |
| 2 | nit | The known issue still says the engine's involvement is "to confirm" | Fixed: "The engine isn't affected (see Cause)." |
| 3 | nit | The known issue's "checks that it is on" is ambiguous | Fixed: "checks that `maintenance.auto` is `false`" |

**Note:** the regression check guards the setting; it does not reproduce the race. The approved plan accepts
that. The before/after proof under parallel load is in `work.md`, *Context and decisions*.

The fixes after this round change only `docs/`.
