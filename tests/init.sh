#!/usr/bin/env bash
# The terminal setup wizard (oomm.sh init) and the installer's offer of it. Usage: bash tests/init.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
Q="$TEMPLATE/.oomm/init-questions.json"

# The questions file: every question names a known section, and its default and change apply cleanly to the
# template's settings, so the wizard and the oomm-init skill can rely on it.
t "questions: valid JSON" 0 "$(jq empty "$Q" >/dev/null 2>&1; echo $?)"
t "questions: known sections" 0 "$(jq '[.sections[].id] as $s | [.questions[] | select(.section as $x | $s | index($x) | not)] | length' "$Q")"
P=$(jq -sc 'map({(.preset): .}) | add' "$TEMPLATE"/.oomm/presets/*.json)
D='{"name":"x","description":"","type":"api","codebase":"new","github":true,"people":[],"me":{"name":"A","email":"a@x.io"},"tools":[]}'
bad=""
while IFS= read -r q; do
  c=$(jq '.team.mode = "team"' "$TEMPLATE/.oomm/config.json")
  def=$(jq -c --argjson d "$D" "{c: ., d: \$d} | $(jq -r .default <<<"$q")" <<<"$c" 2>/dev/null) || { bad="$bad $(jq -r .id <<<"$q")"; continue; }
  jq -e --argjson v "$def" --argjson p "$P" "$(jq -r .apply <<<"$q")" <<<"$c" >/dev/null 2>&1 || bad="$bad $(jq -r .id <<<"$q")"
done < <(jq -c '.questions[]' "$Q")
t "questions: defaults and changes apply" "" "$bad"

# repo DIR: a small project with a README, a package.json and one commit, not yet using Oomm
repo() {
  mkdir -p "$1" && cd "$1" && git init -q -b main && git config user.name "Pat Lee" && git config user.email pat@example.com
  printf '# Shop\n\nA small shop API for selling socks.\n' >README.md
  echo '{"name": "shop", "scripts": {"test": "node --test"}, "dependencies": {"express": "4"}}' >package.json
  git add -A && git commit -qm init
}

# Installing without a terminal asks nothing and says how to set up later.
repo "$W/plain"
out=$($B "$NEWSETUP/install.sh" . --tools claude 2>&1 </dev/null)
t "install: no terminal, no questions" false "$(jq -r .initialized .oomm/config.json)"
t "install: next steps name init" 1 "$(grep -c 'bash .oomm/oomm.sh init' <<<"$out")"
out=$($B "$NEWSETUP/install.sh" . --no-init 2>&1 </dev/null)
t "install: --no-init asks nothing" false "$(jq -r .initialized .oomm/config.json)"

# --init with no answers: the recommended setup, detected from the repository.
repo "$W/quick"
out=$($B "$NEWSETUP/install.sh" . --tools claude --init 2>&1 </dev/null); rc=$?
t "install --init: succeeds" 0 "$rc"
t "install --init: set up" true "$(jq -r .initialized .oomm/config.json)"
t "install --init: name detected" shop "$(jq -r .project.name .oomm/config.json)"
t "install --init: description from README" "A small shop API for selling socks." "$(jq -r .project.description .oomm/config.json)"
t "install --init: type detected" api "$(jq -r .project.type .oomm/config.json)"
t "install --init: test command detected" "npm run test" "$(jq -r .commands.test .oomm/config.json)"
t "install --init: solo" solo "$(jq -r .team.mode .oomm/config.json)"
t "install --init: AGENTS.md project block" 1 "$(grep -c '^# shop$' AGENTS.md)"
t "install --init: description in AGENTS.md" 1 "$(grep -c '^A small shop API for selling socks.$' AGENTS.md)"
t "install --init: process change recorded" 1 "$(grep -c 'Set up the process: standard preset, solo (oomm.sh init)' docs/process-changes.md)"
t "install --init: next steps say commit" 1 "$(grep -c 'Change the setup any time' <<<"$out")"
t "install --init: valid" 0 "$($B .oomm/oomm.sh validate >/dev/null 2>&1; echo $?)"

# A team, typed: fast path, a description, team, roles product owner and QA, two members, tools kept.
repo "$W/team"
$B "$NEWSETUP/install.sh" . --tools claude --no-init >/dev/null 2>&1 </dev/null
answers=$(printf '%s\n' "" "A sock shop API." 2 "1 3" "1: tech-lead, developer, product-owner, qa" \
  "Ana Ruiz <ana@example.com> @anaruiz: tech-lead" "" "" y)
out=$($B .oomm/oomm.sh init <<<"$answers" 2>&1); rc=$?
t "team: saved" 0 "$rc"
t "team: description typed" "A sock shop API." "$(jq -r .project.description .oomm/config.json)"
t "team: mode" team "$(jq -r .team.mode .oomm/config.json)"
t "team: roles kept in order" "product-owner tech-lead developer qa" "$(jq -r '.team.roles | join(" ")' .oomm/config.json)"
t "team: members" "Pat Lee:developer,product-owner,qa,tech-lead Ana Ruiz:tech-lead" \
  "$(jq -r '[.team.members[] | "\(.name):\(.roles | join(","))"] | join(" ")' .oomm/config.json)"
t "team: handle stored" anaruiz "$(jq -r '.team.members[1].github' .oomm/config.json)"
t "team: dropped role's approvals move" "product-owner" "$(jq -r '.team.approvers.spec | join(" ")' .oomm/config.json)"
t "team: dropped role's stages move" "product-owner developer" "$(jq -r '"\(.team.phase_owners.requirement) \(.team.phase_owners.deploy)"' .oomm/config.json)"
t "team: valid" 0 "$($B .oomm/oomm.sh validate >/dev/null 2>&1; echo $?)"
t "team: bad answers asked again" yes "$(cd "$W/plain" && printf '%s\n' "" "" 7 x 2 | $B .oomm/oomm.sh init 2>&1 | grep -q 'Type a number from 1 to 2' && echo yes)"

# Changing one part later: only that section's questions; --set answers without asking.
cp .oomm/config.json "$W/before.json"
out=$($B .oomm/oomm.sh init --section process --set preset=strict 2>&1 </dev/null); rc=$?
t "change: saved" 0 "$rc"
t "change: preset" strict "$(jq -r .process.preset .oomm/config.json)"
t "change: strict gates" 1 "$(jq '.process.gates | index("qa") != null | if . then 1 else 0 end' .oomm/config.json)"
t "change: other sections untouched" "$(jq -c .team "$W/before.json")" "$(jq -c .team .oomm/config.json)"
t "change: recorded" 1 "$(grep -c 'Changed: process (oomm.sh init)' docs/process-changes.md)"
t "change: unknown section refused" 1 "$($B .oomm/oomm.sh init --section nope </dev/null >/dev/null 2>&1; echo $?)"

# Answering no at the end, or settings that don't validate, change nothing.
cp .oomm/config.json "$W/before.json"
printf '1\n\nA new description.\n\n\nn\n' | $B .oomm/oomm.sh init >/dev/null 2>&1
t "no: nothing saved" "$(jq -S . "$W/before.json")" "$(jq -S . .oomm/config.json)"
out=$($B .oomm/oomm.sh init --section team --set 'members=[{"name": "Solo Dev", "email": "s@x.io", "roles": ["developer"]}]' 2>&1 </dev/null); rc=$?
t "invalid: refused" 1 "$rc"
t "invalid: says why" yes "$(grep -q 'nobody in the roster can approve' <<<"$out" && echo yes)"
t "invalid: nothing saved" "$(jq -S . "$W/before.json")" "$(jq -S . .oomm/config.json)"
t "invalid: no copy left behind" 0 "$(find .oomm -name 'config.json.init.*' | wc -l | tr -d ' ')"

# Tools: the answer decides which tools get files.
$B .oomm/oomm.sh init --section integrations --set 'tools=["cursor"]' </dev/null >/dev/null 2>&1
t "tools: enabled" '["cursor"]' "$(jq -c .tools.enabled .oomm/config.json)"
t "tools: cursor files written" yes "$(if [ -d .cursor ]; then echo yes; else echo no; fi)"
t "tools: claude files removed" no "$(if [ -d .claude/skills/oomm-intake ]; then echo yes; else echo no; fi)"
finish init
