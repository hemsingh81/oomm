#!/usr/bin/env bash
# install.sh: merging into a repository that has its own AGENTS.md, CLAUDE.md and settings; upgrade.
# Usage: bash tests/install.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
N=$NEWSETUP; R=$W/repo
mkdir -p "$R"; cd "$R"; git init -q -b main; git config user.name A; git config user.email a@x.io
printf '# Our agent rules\nUse pnpm.\n' > AGENTS.md
printf '# Claude notes\nBe brief.\n' > CLAUDE.md
mkdir -p .claude; echo '{"permissions":{"allow":["Bash(pnpm test)"]}}' > .claude/settings.json
printf '*.png binary\n' > .gitattributes
mkdir -p src; echo x > src/a.js; git add -A; git commit -qm init
# review finding 1: run from an AI session whose project is another repository
O2=$W/other; mkdir -p "$O2"; git -C "$O2" init -q
out=$(CLAUDE_PROJECT_DIR="$O2" $B "$N/install.sh" "$R" --tools claude,copilot,codex 2>&1); rc=$?
t "session's own project untouched" "|0" "$(git -C "$O2" config core.hooksPath)|$(ls -A "$O2" | grep -vc '^.git$')"
t "install exit 0" 0 "$rc"
t "own AGENTS.md kept on top" "# Our agent rules" "$(head -1 AGENTS.md)"
t "oomm added to AGENTS.md" 1 "$(grep -c '^# Oomm: how this team works' AGENTS.md)"
t "CLAUDE.md imports AGENTS.md" 1 "$(grep -c '^@AGENTS.md$' CLAUDE.md)"
t "CLAUDE.md own notes kept" 1 "$(grep -c 'Be brief.' CLAUDE.md)"
t "own permissions kept" "Bash(pnpm test)" "$(jq -r '.permissions.allow[0]' .claude/settings.json)"
t "hooks added" 3 "$(jq '[.. | strings | select(contains(".oomm/hooks/run.sh"))] | length' .claude/settings.json)"
t "gitattributes merged" "1 1" "$(grep -c 'png binary' .gitattributes) $(grep -c 'merge=union' .gitattributes | awk '{print ($1>0)}')"
t "only chosen tools" "yes yes no no" "$([ -f .codex/hooks.json ] && echo yes || echo no) $([ -f .github/hooks/oomm.json ] && echo yes || echo no) $([ -d .gemini ] && echo yes || echo no) $([ -f .kiro/hooks/oomm.json ] && echo yes || echo no)"
t "git hook installed" .oomm/githooks "$(git config core.hooksPath)"
t "tools check ok" 0 "$(bash .oomm/oomm.sh tools check >/dev/null 2>&1; echo $?)"
t "next steps printed" 1 "$(echo "$out" | grep -c 'Next steps')"
git add -A; t "first commit allowed (process files only)" 0 "$(git commit -qm adopt >/dev/null 2>&1; echo $?)"
# local changes the upgrade must keep
# review 2, finding 6: missing settings come back (inside models too); removed tiers stay removed
jq '.project.name = "kept" | del(.models.tools.devin) | .models.routing = "advise" | del(.process.tiers.spike) | del(.tracker)' .oomm/config.json > c && mv c .oomm/config.json
echo "custom" > docs/product/overview.md
printf '\n## After Oomm\nmore rules\n' >> AGENTS.md
echo "# old engine" >> .oomm/lib.sh
sedi 's/^# Oomm: how this team works (mandatory)$/# Oomm: OLD HEADING/' AGENTS.md
out=$($B "$N/install.sh" "$R" --upgrade 2>&1); rc=$?
t "upgrade exit 0" 0 "$rc"
t "upgrade keeps settings" "kept advise" "$(jq -r .project.name .oomm/config.json) $(jq -r .models.routing .oomm/config.json)"
t "upgrade adds missing settings" "opus true" "$(jq -r .models.tools.devin.deep .oomm/config.json) $(jq 'has("tracker")' .oomm/config.json)"
t "upgrade keeps a removed tier removed" false "$(jq '.process.tiers | has("spike")' .oomm/config.json)"
t "upgrade leaves no temp file" no "$([ -e .oomm/config.json.oomm ] && echo yes || echo no)"
t "engine replaced" 0 "$(grep -c '# old engine' .oomm/lib.sh)"
t "config kept" kept "$(jq -r .project.name .oomm/config.json)"
t "docs kept" custom "$(cat docs/product/overview.md)"
t "AGENTS.md process replaced" "0 1" "$(grep -c 'OLD HEADING' AGENTS.md) $(grep -c '^# Oomm: how this team works' AGENTS.md)"
t "AGENTS.md own parts kept" "1 1" "$(grep -c 'Use pnpm.' AGENTS.md) $(grep -c 'more rules' AGENTS.md)"
t "tool choice kept" "yes no" "$([ -f .codex/hooks.json ] && echo yes || echo no) $([ -d .gemini ] && echo yes || echo no)"
t "upgrade without install refused" 1 "$(mkdir -p "$R-empty"; git -C "$R-empty" init -q; $B "$N/install.sh" "$R-empty" --upgrade >/dev/null 2>&1; echo $?)"
t "not the top level refused" 1 "$($B "$N/install.sh" "$R/src" >/dev/null 2>&1; echo $?)"
finish install
