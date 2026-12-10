#!/usr/bin/env bash
# Related context (oomm.sh related): docs pages and past work items that share code with a work item.
# Usage: bash tests/related.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
R=$W/r
new_repo "$R"
cd "$R" || exit 1
O() { $B .oomm/oomm.sh "$@"; }

item() {   # ID TIER PHASE TITLE: a work item in docs/work/ (not committed)
  mkdir -p "docs/work/$1"
  sed -e "s/^id: .*/id: $1/" -e "s/^tier: [a-z]*/tier: $2/" -e "s/^phase: [a-z-]*/phase: $3/" \
      -e "s/^title: .*/title: $4/" -e "s/^branch: .*/branch: main/" docs/work/_templates/work.md >"docs/work/$1/work.md"
  printf '| When (UTC) | Phase | Note | Who |\n|---|---|---|---|\n| 2026-01-01 | %s | Work item created (%s). | Dev One <dev@x.io> |\n' "$3" "$2" >"docs/work/$1/log.md"
}
page() {   # PATH TITLE SOURCES [STATUS]
  mkdir -p "$(dirname "$1")"
  printf -- '---\ntitle: %s\nsources: %s\nstatus: %s\nowner: Dev One\n---\n\n# %s\n' "$2" "$3" "${4:-}" "$2" >"$1"
}

mkdir -p src/billing src/api
for f in src/billing/tax.js src/billing/export.js src/api/x.js src/other.js; do echo "// $f" >"$f"; done
page docs/adr/0004-tax-rounding.md "Round tax per line" "src/billing/"
page docs/known-issues/api-timeouts.md "API timeouts" "src/api/" open
page docs/improvements/billing-format.md "Billing formats" "src/billing/tax.js, src/billing/export.js"
page docs/architecture/other.md "The other module" "src/other.js"
git add -A && git commit -qm "code and docs"

# Past work: F-12 changed tax.js (with a retro), F-13 changed export.js.
item F-12 feature done "Invoice export"; echo retro >docs/work/F-12/retro.md; echo "// v2" >>src/billing/tax.js
git add -A && GIT_COMMITTER_DATE="2026-01-01T00:00:00Z" git commit -qm "F-12"
item F-13 bug done "Export crash"; echo "// fix" >>src/billing/export.js
git add -A && git commit -qm "F-13"

# The item in progress, on its own branch, changing tax.js and export.js.
git switch -qc feature/N-1
item N-1 feature implement "Tax per country"; sedi 's/^branch: .*/branch: feature\/N-1/' docs/work/N-1/work.md
echo "// country" >>src/billing/tax.js; echo "// country" >>src/billing/export.js
git add -A && git commit -qm "N-1 work"

out=$(O related N-1)
t "AC-1: ADR on the shared folder" 1 "$(grep -c '^- docs/adr/0004-tax-rounding.md (adr): Round tax per line - src/billing/export.js, src/billing/tax.js$' <<<"$out")"
t "AC-2: a page on other code is left out" 0 "$(grep -c 'api-timeouts' <<<"$out")"
t "AC-3: past item with its retro" 1 "$(grep -c '^- F-12 Invoice export (feature, done; retro) - src/billing/tax.js$' <<<"$out")"
t "AC-3: the other past item" 1 "$(grep -c '^- F-13 Export crash (bug, done) - src/billing/export.js$' <<<"$out")"
t "AC-4: most shared first" "docs/adr/0004-tax-rounding.md docs/improvements/billing-format.md" \
  "$(grep '^- docs/' <<<"$out" | awk '{print $2}' | head -2 | sort | tr '\n' ' ' | sed 's/ $//')"
t "AC-4: newest past item first when tied" "F-13" "$(grep '^- F-1' <<<"$out" | head -1 | awk '{print $2}')"
t "files shown" 1 "$(grep -c '^Related to N-1, by shared code (2 file(s): src/billing/export.js, src/billing/tax.js)' <<<"$out")"
t "docs/ files aren't code" 0 "$(O related N-1 --json | jq '[.files[] | select(startswith("docs/"))] | length')"
lim=$(O related N-1 --limit 1)
t "AC-5: limit per group" 2 "$(grep -c '^- ' <<<"$lim")"
t "AC-5: how many more (pages and items)" 2 "$(grep -c '^  +1 more (--limit 2)$' <<<"$lim")"
j=$(O related N-1 --json)
t "AC-9: json" "N-1 2 2 2 0 0" "$(jq -r '"\(.id) \(.files | length) \(.pages | length) \(.items | length) \(.more.pages) \(.more.items)"' <<<"$j")"
t "AC-9: json item fields" "F-12 feature done retro src/billing/tax.js" \
  "$(jq -r '.items[] | select(.id == "F-12") | "\(.id) \(.tier) \(.phase) \(.has | join(",")) \(.shared | join(","))"' <<<"$j")"

# AC-7: a path named in the plan counts before any code changes; AC-8: --files.
item P-1 feature plan "Plan only"; sedi 's/^branch: .*/branch: feature\/P-1/' docs/work/P-1/work.md
printf '# Plan\nChange `src/api/x.js` and `src/missing.js`; run `npm test`.\n' >docs/work/P-1/plan.md
t "AC-7: path from the plan" 1 "$(O related P-1 | grep -c '^- docs/known-issues/api-timeouts.md (known-issues, open): API timeouts - src/api/x.js$')"
t "AC-7: missing paths ignored" '["src/api/x.js"]' "$(O related P-1 --json | jq -c .files)"
printf 'See `src/billing/tax.js:12` and `src/api/`.\n' >docs/work/P-1/implementation-plan.md
t "plan paths: path:line and folders" '["src/api/x.js","src/billing/tax.js"]' "$(O related P-1 --json | jq -c .files)"
rm docs/work/P-1/implementation-plan.md
t "AC-8: --files adds files" 1 "$(O related P-1 --files src/other.js | grep -c '^- docs/architecture/other.md (architecture): The other module - src/other.js$')"
t "AC-8: ./ prefix accepted" 1 "$(O related P-1 --files ./src/other.js | grep -c 'architecture/other.md')"

# AC-10: nothing related / nothing known; AC-11: unknown id and bad options.
item Q-1 trivial implement "Quiet"
t "AC-10: no files known" 1 "$(O related Q-1 | grep -c '^No code files are known for Q-1 yet')"
t "AC-10: exit 0" 0 "$(O related Q-1 >/dev/null; echo $?)"
echo x >lonely.txt
t "AC-10: nothing shares code" 1 "$(O related Q-1 --files lonely.txt | grep -c '^Nothing in docs/ or past work items shares code with Q-1')"
t "AC-11: unknown id" 1 "$(O related nope >/dev/null 2>&1; echo $?)"
t "AC-11: unknown option" 1 "$(O related N-1 --bogus >/dev/null 2>&1; echo $?)"
t "bad limit" 1 "$(O related N-1 --limit x >/dev/null 2>&1; echo $?)"
t "limit 0 refused" 1 "$(O related N-1 --limit 0 >/dev/null 2>&1; echo $?)"
rm -rf docs/work/P-1 docs/work/Q-1 lonely.txt

# AC-6: once merged, from the default branch, the files come from the item's commits.
git switch -q main && git merge -q --no-ff feature/N-1 -m "Merge N-1"
t "AC-6: merged item, files from its commits" '["src/billing/export.js","src/billing/tax.js"]' "$(O related N-1 --json | jq -c .files)"
t "AC-6: past items still found" "F-12,F-13" "$(O related N-1 --json | jq -r '[.items[].id] | sort | join(",")')"
git switch -qc feature/M-1; item M-1 feature implement "Merged later"; sedi 's/^branch: .*/branch: feature\/M-1/' docs/work/M-1/work.md
git add -A && git commit -qm "M-1 docs"; echo "// m" >>src/api/x.js; git add -A && git commit -qm "code only"
git switch -q main && git merge -q --no-ff feature/M-1 -m "Merge M-1"
t "merge commit: code committed apart from the docs" '["src/api/x.js"]' "$(O related M-1 --json | jq -c .files)"
item S-0 trivial implement "Solo on main"; echo "// s" >>src/other.js
t "item on the default branch: uncommitted changes" '["src/other.js"]' "$(O related S-0 --json | jq -c .files)"
git checkout -q -- src/other.js; rm -rf docs/work/S-0
t "F-12 sees N-1 as related" 1 "$(O related F-12 | grep -c '^- N-1 Tax per country')"

# AC-12: the skills and AGENTS.md use it.
for s in oomm-intake oomm-plan oomm-implement oomm-review; do
  t "AC-12: $s runs it" 1 "$(grep -c 'oomm.sh related <id>' "$TEMPLATE/.agents/skills/$s/SKILL.md" | awk '{print ($1 > 0)}')"
done
t "AC-12: AGENTS.md lists it" 1 "$(grep -c 'oomm.sh related' "$TEMPLATE/AGENTS.md" | awk '{print ($1 > 0)}')"

# git's background auto maintenance (a repack after a commit) races the 200 commits below and can lose HEAD
t "fixture: git auto maintenance is off" false "$(git config maintenance.auto)"

# Speed: 200 past items and 100 pages, under 2 seconds.
for i in $(seq 1 100); do page "docs/architecture/m$i.md" "Module $i" "src/m$i/"; done
git add -A && git commit -qm pages
for i in $(seq 1 200); do
  mkdir -p "src/m$((i % 100 + 1))"; echo "$i" >>"src/m$((i % 100 + 1))/a.js"; item "S-$i" feature done "Item $i"
  git add -A && git commit -qm "S-$i"
done
git switch -qc feature/T-1; item T-1 feature implement "Timed"; sedi 's/^branch: .*/branch: feature\/T-1/' docs/work/T-1/work.md
for i in 1 2 3 4 5; do echo 1 >>"src/m$i/a.js"; done; echo 1 >>src/billing/tax.js
TIMEFORMAT=%R
# fastest of 3 runs: a busy shared CI runner only ever adds time, so the minimum is the steady measure
secs=999; for _ in 1 2 3; do
  s=$( { time O related T-1 >"$W/out" 2>"$W/err"; } 2>&1 ); cat "$W/err" >&2
  secs=$(awk -v a="$secs" -v b="$s" 'BEGIN { print (b < a ? b : a) }')
done
out=$(cat "$W/out")
t "speed: under 2 s with 200 items and 100 pages (fastest of 3: ${secs}s)" 1 "$(awk -v s="$secs" 'BEGIN { print (s < 2.0) }')"
t "speed: results" 5 "$(grep -c '^- docs/' <<<"$out")"
t "speed: past items capped at 5" 1 "$(grep -cE '^  \+[0-9]+ more \(--limit [0-9]+\)$' <<<"$out" | awk '{print ($1 > 0)}')"
finish related
