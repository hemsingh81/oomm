# Requirement: related speed test fails now and then with could not parse HEAD

## The bug
`tests/related.sh` sometimes fails its two speed checks: "results" is 0 instead of 5, and the "+N more" line is
missing. Before that it prints `fatal: could not parse HEAD` dozens of times while it makes 200 commits
(`tests/related.sh:105-108`). It fails more often when the machine is busy, and a rerun usually passes, so
`tests/run-all.sh` fails at random. Known issue: `docs/known-issues/2026-12-09-related-speed-test-fails-now-and-then-with-could-n.md`.

## Reproduce
Found by the investigator, 2026-12-10, on git 2.54.0 (Apple Git-157):
- **Natural load:** 8 copies of `bash tests/related.sh` in parallel. 1 of 8 failed in each of 2 rounds, with
  `error: bad tree object HEAD`, then 64× `fatal: could not parse HEAD`, then the two speed FAILs.
- **Forced:** the same run with `maintenance.geometric-repack.auto=-1` set through `GIT_CONFIG_*`, so every
  commit repacks. 4 of 6 parallel runs had git errors (`packfile … index unavailable`, `failed to insert into
  database`).

## Expected
Every suite passes the same way on a quiet or a busy machine. No git errors while the fixtures are set up.
