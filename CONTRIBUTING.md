# Contributing to Oomm

Thank you for helping. Bug reports, fixes, new AI tool support and better wording are all welcome.

- **Small things** (a typo, a clear bug): open a pull request.
- **Bigger changes** (a new stage, a new tool, a change to how approvals work): open an issue first, so we
  can agree on the approach before you write it.
- **Security problems:** don't open a public issue. See [SECURITY.md](SECURITY.md).

One change per pull request. The `test` workflow runs every suite on Linux (bash 5) and macOS (bash 3.2).
`main` only accepts pull requests that pass it, have the maintainer's approval and have no unresolved
conversations. On a first pull request from a fork, the workflows wait until the maintainer approves the run.

## Running the tests

```bash
bash tests/run-all.sh                            # every suite
OOMM_TEST_BASH=/bin/bash bash tests/run-all.sh   # the same, on macOS's bash 3.2 (the oldest supported)
```

`run-all.sh` runs shellcheck over every script (when it's installed; set `OOMM_REQUIRE_SHELLCHECK=1` to make
a missing shellcheck fail), then the end-to-end, tools, CI, install, setup wizard (`init`), reports and
messages (`reports`), tracker and demo suites, and finally the routing evals.

- **Edit only the sources:** `template/AGENTS.md`, `template/.agents/skills/` and `template/.oomm/agents/`.
  Then run `bash .oomm/oomm.sh tools sync` from `template/` to regenerate each tool's copies.
  `template/.oomm/generated.txt` lists the generated files, and the check fails if any is stale.
- **Keep it portable:** bash 3.2 (no associative arrays, no `mapfile`, no `${var,,}`), and BSD and GNU
  `sed`, `date` and `grep`.
- **Routing:** when a phrasing is misrouted, add a row to
  [`template/.oomm/evals/routing.tsv`](template/.oomm/evals/routing.tsv) before changing a pattern in
  `hooks/prompt-context.sh`.
- **Never needs network access:** the tests run against throwaway git repositories, and the tracker suite
  uses a fake `curl`.

## Making a release (maintainers)

Projects upgrade with `bash .oomm/oomm.sh upgrade`, which downloads the latest GitHub release. So a release
is what users get; `main` between releases isn't.

1. Choose the version, following [semantic versioning](https://semver.org): a **patch** (1.0.1) fixes
   bugs, a **minor** (1.1.0) adds something without breaking existing projects, a **major** (2.0.0) needs
   projects to do something when they upgrade.
2. Put it in `template/.oomm/VERSION` and in `package.json` (a test checks they match).
3. Add a section at the top of [CHANGELOG.md](CHANGELOG.md), headed `## vX.Y.Z (YYYY-MM-DD)`. Write it for
   the teams who use Oomm. If they need to do anything after upgrading, say so under **Upgrade notes**.
4. Merge that to `main`, then tag it and push the tag:
   ```bash
   git tag vX.Y.Z && git push origin vX.Y.Z
   ```
   The `release` workflow checks that the tag matches `VERSION` and `package.json` and has a changelog
   section, runs every suite, builds the release archive (`oomm-vX.Y.Z.tar.gz`) with its `SHA256SUMS` and a
   build attestation, publishes the GitHub release with those files and that section as its notes, and
   publishes the npm package (`npx oomm-ai-kit`). The installer refuses a release without `SHA256SUMS`, so
   never publish one by hand.

**npm, once:** the first version is published by hand (`npm login`, then `npm publish --access public`
from a clean checkout of the release tag). Then, on npmjs.com, open the package's *Settings*, add a
*Trusted publisher* (GitHub Actions; repository `hemsingh81/oomm`; workflow `release.yml`) and set
publishing access to require it. From then on, releases publish themselves with no token stored anywhere.

**If a release fails after the GitHub release step** (npm refused it, say): fix the cause, then re-run the
workflow (`gh run rerun <run id>`). It leaves an existing GitHub release as it is and carries on.

Upgrades must keep each project's own files. `install.sh --upgrade` replaces only the files Oomm owns (see
`owned()` in `install.sh`), and adds new settings to `config.json` without changing existing ones. If a
release renames or removes a setting, the upgrade notes must say what to do.
