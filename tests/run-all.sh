#!/usr/bin/env bash
# Runs every Oomm test suite. Usage: bash tests/run-all.sh   (OOMM_TEST_BASH=/bin/bash to test bash 3.2;
# runs shellcheck first when it is installed: see tests/shellcheck.sh)
cd "$(dirname "$0")" || exit 1
rc=0
# The template itself: valid config, and generated tool files matching their sources
(cd ../template && OOMM_ROOT=$PWD bash .oomm/oomm.sh validate >/dev/null && OOMM_ROOT=$PWD bash .oomm/oomm.sh tools check) || rc=1
for s in shellcheck e2e tools ci install init reports related tracker demo; do bash "$s.sh" || rc=1; done
bash ../template/.oomm/evals/run-routing-evals.sh || rc=1
# ...and in a project that turned the initiative tier off and trimmed the others: the fixtures still work
E=$(mktemp -d "${TMPDIR:-/tmp}/oomm-evals-cfg.XXXXXX"); mkdir -p "$E/docs/work"
cp -R ../template/.oomm "$E/"; cp -R ../template/docs/work/_templates "$E/docs/work/"
jq 'del(.process.tiers.initiative) | .process.tiers.feature = ["implement", "review"]' ../template/.oomm/config.json >"$E/.oomm/config.json"
out=$(bash "$E/.oomm/evals/run-routing-evals.sh") || rc=1; echo "${out##*$'\n'} (initiative tier off, feature tier trimmed)"
rm -rf "$E"
# the runner's fixture tiers are Oomm's defaults: they must match the template config
for tier in feature bug initiative; do
  want=$(jq -c ".process.tiers.$tier" ../template/.oomm/config.json)
  got=$(sed -n "s/.*\.process\.tiers\.$tier = \(\[.*\]\).*/\1/p" ../template/.oomm/evals/run-routing-evals.sh | jq -c .)
  [ "$want" = "$got" ] || { echo "FAIL: run-routing-evals.sh fixture tier $tier ($got) differs from the default config ($want)"; rc=1; }
done
[ $rc = 0 ] && echo "All suites passed." || echo "Some suites failed."
exit $rc
