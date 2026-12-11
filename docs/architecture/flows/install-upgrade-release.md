---
id: install-upgrade-release
title: Install, upgrade and release
owner: tech-lead
last_reviewed: 2026-12-09
sources: install.sh, bin/oomm.js, package.json, .github/workflows/release.yml, template/.oomm/oomm.sh, template/.oomm/tools.sh, template/.oomm/lib.sh, template/.oomm/generated.txt
status: draft
---

# Flow: Install, upgrade and release

**Trigger:** someone installs Oomm (`install.sh` from a clone, `curl … | bash`, or `npx oomm-ai-kit`),
runs `oomm.sh upgrade`, or a maintainer pushes a `vX.Y.Z` tag to this repository. · **Outcome:** the
project has Oomm's files, its per-tool files are generated for the enabled tools, the git hook is set in
this clone; or a verified GitHub release and npm package exist for the tag.

## Install and upgrade

```mermaid
sequenceDiagram
  actor U as Person
  participant N as npx bin/oomm.js
  participant I as install.sh
  participant R as GitHub release
  participant P as Project repo
  participant E as oomm.sh setup
  alt npx
    U->>N: npx oomm-ai-kit path
    N->>I: bash install.sh path
  else curl pipe, or oomm.sh upgrade
    U->>I: no template next to the script
    I->>R: resolve latest, download archive and SHA256SUMS
    R-->>I: oomm-vX.Y.Z.tar.gz, SHA256SUMS
    I->>I: compare SHA-256, optional gh attestation verify
    I->>I: unpack, run the release's own install.sh
  end
  I->>P: copy template files that are missing
  I->>P: on upgrade, replace Oomm-owned files
  I->>P: merge AGENTS.md section, add new config settings, .gitattributes lines
  I->>P: copy itself to .oomm/install.sh
  I->>E: setup with optional tools list
  E->>P: core.hooksPath = .oomm/githooks
  E->>P: tools sync writes per-tool files and generated.txt
  E-->>U: doctor report, next steps
```

## Release of this repository

```mermaid
sequenceDiagram
  actor M as Maintainer
  participant G as GitHub
  participant W as release.yml
  participant R as GitHub release
  participant NPM as npm registry
  M->>G: push tag vX.Y.Z
  G->>W: on push tags v*
  W->>W: tag = VERSION = package.json, changelog section exists
  W->>W: bash tests/run-all.sh with shellcheck required
  W->>W: git archive to oomm-vX.Y.Z.tar.gz, sha256sum to SHA256SUMS
  W->>G: attest build provenance of the archive
  W->>R: gh release create with archive, SHA256SUMS, changelog notes
  W->>NPM: npm publish via trusted publishing
```

## Steps
| # | Step | Code | Notes |
|---|------|------|-------|
| 1 | `npx oomm-ai-kit [path]` runs the packaged `install.sh` with bash, default path `.` | `bin/oomm.js:8-13`, `package.json:27-35` | Package ships `bin/`, `install.sh`, `template/`, `CHANGELOG.md` |
| 2 | No `template/` beside the script: resolve the version (`OOMM_VERSION`, default latest via the releases redirect) | `install.sh:29-39` | `.oomm/install.sh` in a project has no template, so it always downloads |
| 3 | Download `oomm-vX.Y.Z.tar.gz` and `SHA256SUMS`; refuse on mismatch or no hashing tool | `install.sh:40-53` | `OOMM_ALLOW_UNVERIFIED=1` only for releases without checksums (`:54-60`) |
| 4 | `OOMM_REQUIRE_ATTESTATION=1`: `gh attestation verify` must pass | `install.sh:61-68` | |
| 5 | Unpack and run the release's own `install.sh` with the same arguments | `install.sh:69-77` | |
| 6 | Checks: target is a git top-level, git and jq present; upgrade needs an existing install and a settings format not newer than the release | `install.sh:92-107` | |
| 7 | Copy every template file that is missing; on `--upgrade` replace files Oomm owns (`.oomm/*` except `config.json` and `generated.txt`, `oomm-*` skills, work templates, `oomm.yml`) | `install.sh:119-149` | Generated tool files are skipped, never copied (`:138-141`) |
| 8 | Copy the installer to `.oomm/install.sh` for later upgrades | `install.sh:152-156` | |
| 9 | `AGENTS.md`: create, append, or on upgrade replace only the `oomm:process` section | `install.sh:158-174` | |
| 10 | `config.json` on upgrade: add new sections and `models` entries, keep existing values | `install.sh:176-194` | |
| 11 | Add missing `.gitattributes` lines; make scripts executable | `install.sh:196-203` | |
| 12 | `oomm.sh setup [--tools …]` with `OOMM_ROOT` pinned to the target | `install.sh:207-212`, `template/.oomm/tools.sh:489-520` | Sets `core.hooksPath` unless another manager owns it (`tools.sh:499-507`) |
| 13 | `tools sync`: `generate_all` writes each enabled tool's files; removes files it generated before but no longer does; rewrites `.oomm/generated.txt` | `template/.oomm/tools.sh:135-313`, `:347-363` | Shared files (`CLAUDE.md`, `GEMINI.md`, settings JSON) get only a marked block or Oomm's hooks merged in (`:66-101`) |
| 14 | `doctor` checks bash, git, jq, config, line endings, git hook, tool files, tracker credentials, newer release | `template/.oomm/tools.sh:522-568` | |
| 15 | First install at a terminal offers `oomm.sh init` | `install.sh:220-232` | `--init` / `--no-init` override |
| 16 | `oomm.sh upgrade [<version>]` execs `.oomm/install.sh <root> --upgrade` with `OOMM_REPO` from `updates.source` | `template/.oomm/oomm.sh:1172-1185`, `template/.oomm/lib.sh:170` | `upgrade --check` prints a notice when a newer release exists (`lib.sh:184-192`); the daily CI report includes it (`template/.oomm/ci/oomm-due.sh:10`) |
| 17 | Release workflow on `v*` tags: version and changelog checks | `.github/workflows/release.yml:5-7`, `:19-25` | |
| 18 | Run every suite with shellcheck required | `.github/workflows/release.yml:26-29` | |
| 19 | Build archive with `git archive` and its `SHA256SUMS`; attest provenance | `.github/workflows/release.yml:33-41` | Permissions `id-token`, `attestations` (`:9-12`) |
| 20 | Create the GitHub release with both files; an existing release is left untouched | `.github/workflows/release.yml:42-52` | Installers check those files, so they are never replaced |
| 21 | Publish to npm via trusted publishing; skipped if the package isn't on npm yet or the version exists | `.github/workflows/release.yml:53-70` | First version is published by hand (`CONTRIBUTING.md`, *Making a release*) |

## Failure handling
| What fails | What happens | What the user sees |
|------------|--------------|--------------------|
| Download or checksum mismatch | Nothing installed, exit 1 | "doesn't match the SHA-256 in the release's SHA256SUMS; not installing it" (`install.sh:50`) |
| Attestation required but unverifiable | Nothing installed | "couldn't verify the attestation …" (`install.sh:65`) |
| Project settings newer than the release | Upgrade refused | "install a newer release" (`install.sh:105-106`) |
| `config.json` merge fails on upgrade | Config left as is | "couldn't add new settings automatically; compare it with …" (`install.sh:190-193`) |
| Generated file edited by hand | `tools check` fails in `doctor` and the PR check | List of files; "run: bash .oomm/oomm.sh tools sync" (`tools.sh:377-381`) |
| Tag doesn't match `VERSION` / `package.json`, or no changelog section | Release job fails before publishing | `::error::` annotation (`release.yml:22-25`) |
| npm refuses (trusted publisher not linked) | GitHub release kept; job fails; re-run after fixing | `::error::npm refused the publish …` (`release.yml:67-70`) |

## Related
[Architecture overview](../overview.md) · [Edit guard and PR check](edit-guard-and-pr-check.md)
(`tools check` in CI) · `CONTRIBUTING.md` *Making a release* · `template/.oomm/TOOLS.md`.
