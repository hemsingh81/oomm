#!/usr/bin/env bash
# Static analysis of every Oomm shell script with shellcheck (settings in ../.shellcheckrc).
# Usage: bash tests/shellcheck.sh
#   SHELLCHECK=/path/to/shellcheck         a shellcheck that isn't on PATH
#   OOMM_SHELLCHECK_SEVERITY=style         stricter (default: warning, i.e. warnings and errors)
#   OOMM_REQUIRE_SHELLCHECK=1              fail, instead of skipping, when shellcheck is missing (CI)
cd "$(dirname "$0")/.." || exit 1
SC=${SHELLCHECK:-shellcheck}
if ! command -v "$SC" >/dev/null 2>&1; then
  how="macOS 'brew install shellcheck', Debian/Ubuntu 'sudo apt install shellcheck', Windows 'winget install koalaman.shellcheck'"
  if [ "${OOMM_REQUIRE_SHELLCHECK:-}" = 1 ]; then echo "shellcheck: FAILED: not installed ($how)"; exit 1; fi
  echo "shellcheck: SKIPPED: not installed ($how)"
  exit 0
fi
files=()
while IFS= read -r f; do files+=("$f"); done < <(
  { find install.sh tests template/.oomm -name '*.sh' -type f; echo template/.oomm/githooks/pre-commit; } | sort
)
echo "$("$SC" --version | sed -n 's/^version: /shellcheck /p'): ${#files[@]} scripts"
if "$SC" --external-sources --severity="${OOMM_SHELLCHECK_SEVERITY:-warning}" "${files[@]}"; then
  echo "shellcheck: PASS"
else
  echo "shellcheck: FAIL (fix the code; for a deliberate exception, add '# shellcheck disable=SCxxxx  # why' on the line before)"
  exit 1
fi
