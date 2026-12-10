# Shared helpers for the Oomm test suites (sourced by each suite, not run on its own).
# Each suite builds throwaway git repositories under a temporary folder and removes them when it ends.
# OOMM_TEST_BASH picks the bash the engine runs under (macOS: /bin/bash is 3.2, the oldest supported).
set -u
TESTS=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
NEWSETUP=$(cd "$TESTS/.." && pwd)
TEMPLATE="$NEWSETUP/template"
# shellcheck disable=SC2034  # used by the suites that source this file
B=${OOMM_TEST_BASH:-bash}
# The session running the tests may belong to another project (an AI tool sets CLAUDE_PROJECT_DIR, CI
# sets OOMM_*): none of that may leak into the repositories under test.
unset CLAUDE_PROJECT_DIR OOMM_ROOT OOMM_CONFIG OOMM_BIN OOMM_IGNORE_FREEZE OOMM_SKIP_HANDOFF CI
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1   # the tester's own git settings don't apply
# No background auto maintenance: after a commit, git 2.5x may start a repack that races the next commits
# in a fixture and deletes objects they still need ("could not parse HEAD").
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=maintenance.auto GIT_CONFIG_VALUE_0=false

W=$(mktemp -d "${TMPDIR:-/tmp}/oomm-test.XXXXXX")
W=$(cd "$W" && pwd -P)
trap 'cd /; rm -rf "$W"' EXIT
export OOMM_REPO="file://$W/no-releases"   # update checks find nothing, without the network

pass=0; fail=0
t() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $1 (want '$2' got '$3')"; fi; }
finish() { echo "$1: PASS=$pass FAIL=$fail"; [ "$fail" = 0 ]; exit $?; }

# sedi EXPR... FILE: in-place sed that works with both GNU and BSD sed
sedi() { local f=${!#}; sed -i.oomm-bak "$@" && rm -f "$f.oomm-bak"; }

# new_repo DIR: a copy of the template as a git repository with one commit, as "Dev One"
new_repo() {
  mkdir -p "$1"; cp -R "$TEMPLATE/." "$1/"; find "$1" -name .DS_Store -delete
  (cd "$1" && git init -q -b main && git config user.name "Dev One" && git config user.email dev@x.io)
}
