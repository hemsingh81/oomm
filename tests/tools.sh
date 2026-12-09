#!/usr/bin/env bash
# Every AI tool: hook adapter input and output formats, tools sync/check/enable/disable, the git hook,
# route, check and pack. Usage: bash tests/tools.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
R=$W/repo; new_repo "$R"; cd "$R" || exit 1
mkdir -p src tests; echo x > src/a.js; echo t > tests/a.test.js
git add -A; git commit -qm init
O() { $B .oomm/oomm.sh "$@"; }
run() { printf '%s' "$3" | $B .oomm/hooks/run.sh "$1" "$2" 2>/dev/null; }
code() { printf '%s' "$3" | $B .oomm/hooks/run.sh "$1" "$2" >/dev/null 2>&1; echo $?; }
jq -n '.initialized=true' >/dev/null
jq '.initialized = true' .oomm/config.json > c && mv c .oomm/config.json

# ---------- pre-tool, no work item: code blocked, docs allowed, in every tool's input format
EA=$(jq -cn --arg f "$R/src/a.js" '{tool_name:"Edit",tool_input:{file_path:$f}}'); ED=$(jq -cn --arg f "$R/docs/x.md" '{tool_name:"Edit",tool_input:{file_path:$f}}')
t "claude Edit code" 2 "$(code claude pre-tool "$EA")"
t "claude Edit docs" 0 "$(code claude pre-tool "$ED")"
t "claude Bash redirect" 2 "$(code claude pre-tool '{"tool_name":"Bash","tool_input":{"command":"echo x > src/a.js"}}')"
t "claude Read ignored" 0 "$(code claude pre-tool '{"tool_name":"Read","tool_input":{"file_path":"src/a.js"}}')"
t "cursor-compat Write" 2 "$(code claude pre-tool '{"tool_name":"Write","tool_input":{"file_path":"src/a.js"}}')"
t "cursor-compat Shell" 2 "$(code claude pre-tool '{"tool_name":"Shell","tool_input":{"command":"sed -i.bak s/x/y/ src/a.js"}}')"
t "cursor-compat Delete" 2 "$(code claude pre-tool '{"tool_name":"Delete","tool_input":{"path":"src/a.js"}}')"
t "devin exec" 2 "$(code claude pre-tool '{"tool_name":"exec","tool_input":{"command":"rm src/a.js"}}')"
t "devin edit" 2 "$(code claude pre-tool '{"tool_name":"edit","tool_input":{"file_path":"src/a.js"}}')"
P=$(printf '*** Begin Patch\n*** Update File: src/a.js\n@@\n-x\n+y\n*** End Patch')
t "codex apply_patch code" 2 "$(code codex pre-tool "$(jq -cn --arg p "$P" '{tool_name:"apply_patch",tool_input:{command:$p}}')")"
PD=$(printf '*** Begin Patch\n*** Add File: docs/n.md\n+hi\n*** End Patch')
t "codex apply_patch docs" 0 "$(code codex pre-tool "$(jq -cn --arg p "$PD" '{tool_name:"apply_patch",tool_input:{input:$p}}')")"
PU=$(printf -- '--- a/src/a.js\n+++ b/src/a.js\n@@\n-x\n+y\n')
t "unified diff in args" 2 "$(code codex pre-tool "$(jq -cn --arg p "$PU" '{tool_name:"apply_patch",tool_input:{patch:$p}}')")"
t "codex allow prints {}" "{}" "$(run codex pre-tool '{"tool_name":"Bash","tool_input":{"command":"ls"}}')"
t "gemini write_file" 2 "$(code gemini pre-tool '{"tool_name":"write_file","tool_input":{"file_path":"src/a.js","content":"y"}}')"
t "gemini replace docs" 0 "$(code gemini pre-tool '{"tool_name":"replace","tool_input":{"file_path":"docs/a.md"}}')"
t "gemini shell" 2 "$(code gemini pre-tool '{"tool_name":"run_shell_command","tool_input":{"command":"echo y >> src/a.js"}}')"
t "copilot edit (args string)" 2 "$(code copilot pre-tool '{"toolName":"edit","toolArgs":"{\"path\":\"src/a.js\"}"}')"
t "copilot create (args object)" 2 "$(code copilot pre-tool '{"toolName":"create","toolArgs":{"path":"src/new.js"}}')"
t "copilot deny json" deny "$(run copilot pre-tool '{"toolName":"bash","toolArgs":"{\"command\":\"echo y > src/a.js\"}"}' | jq -r .permissionDecision)"
t "copilot allow docs" 0 "$(code copilot pre-tool '{"toolName":"edit","toolArgs":{"path":"docs/a.md"}}')"
AG=$(jq -cn --arg f "$R/src/a.js" '{toolCall:{name:"edit_file",args:{Path:$f}}}')
t "antigravity exit 0 on deny" 0 "$(code antigravity pre-tool "$AG")"
t "antigravity deny json" deny "$(run antigravity pre-tool "$AG" | jq -r .decision)"
t "antigravity command" deny "$(run antigravity pre-tool '{"toolCall":{"name":"run_command","args":{"CommandLine":"touch src/z.js"}}}' | jq -r .decision)"
t "antigravity allow" allow "$(run antigravity pre-tool '{"toolCall":{"name":"read_file","args":{"Path":"src/a.js"}}}' | jq -r .decision)"
t "kiro fs_write" 2 "$(code kiro pre-tool '{"tool_name":"fs_write","tool_input":{"path":"src/a.js"}}')"
t "cursor native shell" 2 "$(code cursor pre-tool '{"command":"echo 1 > src/a.js","cwd":"."}')"
t "unknown tool allowed" 0 "$(code claude pre-tool '{"tool_name":"mcp__db__write","tool_input":{"file_path":"src/a.js"}}')"
t "garbage input allowed" 0 "$(code claude pre-tool 'not json')"
t "empty input allowed" 0 "$(code claude pre-tool '')"
t "from a subdirectory" 2 "$(cd src && printf '%s' '{"tool_name":"Edit","tool_input":{"file_path":"a.js"}}' | $B ../.oomm/hooks/run.sh gemini pre-tool >/dev/null 2>&1; echo $?)"

# ---------- prompt and session context
t "claude prompt json" 1 "$(run claude prompt '{"prompt":"lets test the export"}' | jq -r '.hookSpecificOutput.additionalContext' | grep -c 'request to test')"
t "codex prompt plain" 1 "$(run codex prompt '{"prompt":"oomm-status"}' | grep -c 'RESERVED COMMAND oomm-status')"
t "gemini prompt json" BeforeAgent "$(run gemini prompt '{"prompt":"hi"}' | jq -r .hookSpecificOutput.hookEventName)"
t "kiro prompt plain" 1 "$(run kiro prompt '{"prompt":"oomm-init"}' | grep -c RESERVED)"
a1=$(run antigravity prompt '{"conversationId":"c1","lastUserInput":"oomm-sync"}' | jq -r '.injectSteps[0].systemMessage.systemMessage' | grep -c RESERVED)
a2=$(run antigravity prompt '{"conversationId":"c1","lastUserInput":"oomm-sync"}')
a3=$(run antigravity prompt '{"conversationId":"c1","lastUserInput":"something new"}' | jq -r '.injectSteps | length')
t "antigravity injects once" "1 {} 1" "$a1 $a2 $a3"
t "copilot session" 1 "$(run copilot session '{"sessionId":"s"}' | jq -r .additionalContext | grep -c 'oomm.sh route')"
t "cursor session" 1 "$(run cursor session '{}' | jq -r .additional_context | grep -c 'No active work item')"

# ---------- stop: an item claiming a phase whose approval is missing
git switch -q -c feature/F-1
O new F-1 feature "Invoice export" >/dev/null
sedi 's/^phase:.*/phase: plan/' docs/work/F-1/work.md
t "claude stop blocks (json)" block "$(run claude stop '{"stop_hook_active":false}' | jq -r .decision)"
t "codex stop blocks" block "$(run codex stop '{"stop_hook_active":false}' | jq -r .decision)"
t "copilot agentStop blocks" block "$(run copilot stop '{"stop_hook_active":false}' | jq -r .decision)"
t "gemini AfterAgent exit 2" 2 "$(code gemini stop '{"stop_hook_active":false}')"
t "antigravity continue" continue "$(run antigravity stop '{"continuationActive":false}' | jq -r .decision)"
t "cursor followup" 1 "$(run cursor stop '{"loop_count":0}' | jq -r .followup_message | grep -c 'never approved')"
t "loop guard claude" "" "$(run claude stop '{"stop_hook_active":true}')"
t "loop guard antigravity" allow "$(run antigravity stop '{"continuationActive":true}' | jq -r .decision)"
t "loop guard cursor" allow "$(run cursor stop '{"loop_count":2}' | jq -r .permission)"
t "oomm.sh check fails" 1 "$(O check >/dev/null 2>&1; echo $?)"
sedi 's/^phase:.*/phase: requirement/' docs/work/F-1/work.md
sedi 's/<fill in before stopping>/requirement next/' docs/work/F-1/work.md
t "codex stop allow prints {}" "{}" "$(run codex stop '{"stop_hook_active":false}')"
t "oomm.sh check passes" 0 "$(O check >/dev/null 2>&1; echo $?)"

# ---------- route and pack
t "route names item" 1 "$(O route "let's test the invoice export" | grep -c 'may be about work item F-1')"
t "route reserved" 1 "$(O route "oomm-status" | grep -c RESERVED)"
pk=$(O pack F-1)
t "pack has AGENTS.md" 1 "$(printf '%s' "$pk" | grep -c '^## How the project works')"
t "pack has the process reference" "1 1" "$(printf '%s' "$pk" | grep -c '^## Process reference') $(printf '%s' "$pk" | grep -c '^### After merge')"
t "pack has phase skill" 1 "$(printf '%s' "$pk" | grep -c '^## Your task: the requirement phase')"
t "pack has template" 1 "$(printf '%s' "$pk" | grep -c '^## Template for requirement.md')"
t "pack without id" 0 "$(O pack >/dev/null 2>&1; echo $?)"

# ---------- git pre-commit hook
O setup >/dev/null 2>&1
t "setup installs git hooks" ".oomm/githooks" "$(git config core.hooksPath)"
echo y >> src/a.js; git add src/a.js
t "commit code blocked" 1 "$(git commit -qm code >/dev/null 2>&1; echo $?)"
git reset -q src/a.js; git checkout -q src/a.js
echo note >> docs/work/F-1/work.md; git add -A
t "commit records allowed" 0 "$(git commit -qm records >/dev/null 2>&1; echo $?)"
# an approval made by hand (found by forging one in the sandbox): refused without the engine's log row,
# and always when approvals come only from pull request comments
h=$(git rev-parse HEAD)
sedi 's/^spec_approved:.*/spec_approved: true/; s/^spec_approved_by:.*/spec_approved_by: Pat on 2026-01-01/' docs/work/F-1/work.md; git add docs
t "hand-made approval blocked" 1 "$(git commit -qm forged >/dev/null 2>&1; echo $?)"
t "hand-made approval: says why" 1 "$(git commit -qm forged 2>&1 | grep -c "'spec' marked approved without the log.md row")"
printf '| 2026-01-01 | spec | Approved by Pat: "ok". |\n' >> docs/work/F-1/log.md; git add docs
jq '.process.approvals_via_pr = true' .oomm/config.json > c && mv c .oomm/config.json
t "PR-only approvals: none from a clone" 1 "$(git commit -qm forged 2>&1 | grep -c 'only from /oomm approve comments')"
jq '.process.approvals_via_pr = false' .oomm/config.json > c && mv c .oomm/config.json
t "approval with the engine's log row allowed" 0 "$(git commit -qm approved >/dev/null 2>&1; echo $?)"
git reset -q --hard "$h"
sedi 's/^plan_approved:.*/plan_approved: true/; s/^plan_approved_by:.*/plan_approved_by: EXPEDITED by Dev on 2026-01-01, to be confirmed/' docs/work/F-1/work.md; git add docs
jq '.process.approvals_via_pr = true' .oomm/config.json > c && mv c .oomm/config.json
t "an expedite isn't taken for a hand-made approval" 0 "$(git commit -qm expedited 2>&1 | grep -c 'marked approved')"
jq '.process.approvals_via_pr = false' .oomm/config.json > c && mv c .oomm/config.json
git reset -q --hard "$h"
sedi 's/^phase:.*/phase: implement/' docs/work/F-1/work.md; git add -A
t "commit inconsistent records blocked" 1 "$(git commit -qm skip >/dev/null 2>&1; echo $?)"
git checkout -q docs/work/F-1/work.md
t "merge commits skipped" 0 "$(gd=$(git rev-parse --absolute-git-dir); echo x > "$gd/MERGE_HEAD"; echo y >> src/a.js; git add src/a.js; bash .oomm/githooks/pre-commit >/dev/null 2>&1; echo $?; rm -f "$gd/MERGE_HEAD"; git reset -q src/a.js; git checkout -q src/a.js)"
git config core.hooksPath .husky
t "setup respects husky" 1 "$(O setup 2>/dev/null | grep -c 'already uses')"
git config core.hooksPath .oomm/githooks

# ---------- tools sync keeps other people's settings
jq '.permissions = {"allow":["Bash(npm test)"]} | .hooks.PreToolUse += [{"matcher":"Bash","hooks":[{"type":"command","command":"my-own-hook.sh"}]}]' .claude/settings.json > s && mv s .claude/settings.json
O tools sync >/dev/null
t "own permissions kept" "Bash(npm test)" "$(jq -r '.permissions.allow[0]' .claude/settings.json)"
t "own hook kept" 1 "$(jq '[.. | strings | select(. == "my-own-hook.sh")] | length' .claude/settings.json)"
t "oomm hook not duplicated" 3 "$(jq '[.. | strings | select(contains(".oomm/hooks/run.sh"))] | length' .claude/settings.json)"
O tools disable claude copilot cursor devin >/dev/null
t "disable keeps own settings" "Bash(npm test)|0|1" "$(jq -r '.permissions.allow[0]' .claude/settings.json)|$(jq '[.. | strings | select(contains(".oomm/hooks"))] | length' .claude/settings.json)|$(jq '[.. | strings | select(. == "my-own-hook.sh")] | length' .claude/settings.json)"
t "disable removes claude skills" no "$([ -d .claude/skills ] && echo yes || echo no)"
t "CLAUDE.md removed" no "$([ -f CLAUDE.md ] && echo yes || echo no)"
echo "# Our own notes" > CLAUDE.md
O tools enable all >/dev/null
t "CLAUDE.md keeps own notes" "@AGENTS.md|1" "$(sed -n 2p CLAUDE.md)|$(grep -c 'Our own notes' CLAUDE.md)"
O tools disable gemini >/dev/null
t "gemini settings removed" no "$([ -f .gemini/settings.json ] && echo yes || echo no)"
O tools enable gemini >/dev/null
# review finding 8: PowerShell has no "||" (Windows PowerShell 5.1 rejects it)
t "copilot powershell has no ||" 0 "$(jq -r '.. | .powershell? // empty' .github/hooks/oomm.json | grep -c '||')"
t "tools check after toggles" 0 "$(O tools check >/dev/null 2>&1; echo $?)"
t "doctor runs" 0 "$(O doctor >/dev/null 2>&1; echo $?)"

# ---------- models: deep, standard and light work on fitting models
fmv() { awk -v k="$2" 'NR == 1 { next } $0 == "---" { exit } index($0, k ": ") == 1 { print substr($0, length(k) + 3) }' "$1"; }
hints() { O route 'continue' | grep '^\[oomm\] Model:'; }
t "spec skill on deep model" "opus high" "$(fmv .claude/skills/oomm-spec/SKILL.md model) $(fmv .claude/skills/oomm-spec/SKILL.md effort)"
t "implement skill on standard model" sonnet "$(fmv .claude/skills/oomm-implement/SKILL.md model)"
t "status skill on light model" haiku "$(fmv .claude/skills/oomm-status/SKILL.md model)"
# review 2, finding 3: decisions (tier choice, release, rollback) are never on the light model
t "intake, release, deploy on standard" "sonnet sonnet sonnet" "$(fmv .claude/skills/oomm-intake/SKILL.md model) $(fmv .claude/skills/oomm-release/SKILL.md model) $(fmv .claude/skills/oomm-deploy/SKILL.md model)"
t "monitor stays light" haiku "$(fmv .claude/skills/oomm-monitor/SKILL.md model)"
t "canonical skill has no model" "" "$(fmv .agents/skills/oomm-spec/SKILL.md model)"
t "claude subagent: deep" "opus high" "$(fmv .claude/agents/investigator.md model) $(fmv .claude/agents/investigator.md effort)"
t "claude subagent: light" haiku "$(fmv .claude/agents/runner.md model)"
t "codex subagent: effort only" "0 high" "$(grep -c '^model = ' .codex/agents/author.toml) $(sed -n 's/^model_reasoning_effort = "\(.*\)"/\1/p' .codex/agents/author.toml)"
t "codex runner low effort" low "$(sed -n 's/^model_reasoning_effort = "\(.*\)"/\1/p' .codex/agents/runner.toml)"
t "gemini: no pinned model by default" "" "$(fmv .gemini/agents/author.md model)"
# review 2, finding 10: Devin reads .agents/agents too, so each subagent is written to one folder only
t "antigravity + devin: shared, no model" "no |" "$([ -d .devin/agents ] && echo yes || echo no) |$(fmv .agents/agents/reviewer.md model)"
O tools disable devin >/dev/null
t "antigravity alone: tiers" "pro flash " "$(fmv .agents/agents/reviewer.md model) $(fmv .agents/agents/runner.md model) $(fmv .agents/agents/qa.md model)"
O tools disable antigravity >/dev/null; O tools enable devin >/dev/null
t "devin alone: .devin/agents only" "opus swe no" "$(fmv .devin/agents/author.md model) $(fmv .devin/agents/runner.md model) $([ -d .agents/agents ] && echo yes || echo no)"
O tools enable antigravity >/dev/null
t "models set refuses tools without model fields" 1 "$(O models set copilot deep x >/dev/null 2>&1; echo $?)"
O models set codex deep gpt-6.2-astra >/dev/null
t "codex pinned model" 1 "$(grep -c '^model = "gpt-6.2-astra"' .codex/agents/reviewer.toml)"
t "models shows tools" 1 "$(O models | grep -c '^| claude | opus | sonnet | haiku |')"
# review 2, finding 9: the classes listing shows skills too; spike drafts with author
t "models lists skill classes" 1 "$(O models | grep -c '^light: .*skills oomm-status')"
t "spike skill drafts with author" 1 "$(grep -c 'have `author` write `spike.md`' .claude/skills/oomm-spike/SKILL.md)"
O models set claude deep fable >/dev/null
t "models set regenerates" fable "$(fmv .claude/skills/oomm-plan/SKILL.md model)"
O models class oomm-status standard >/dev/null
t "models class moves a skill" sonnet "$(fmv .claude/skills/oomm-status/SKILL.md model)"
t "models class rejects unknown" 1 "$(O models class nothing deep >/dev/null 2>&1; echo $?)"
# review 2, finding 1: qa is a phase and a subagent; the command asks which, and either can be moved
t "models class: ambiguous name refused" 1 "$(O models class qa light 2>&1 | grep -c 'say which')"
O models class agent:qa light >/dev/null
t "models class agent:qa" "haiku standard" "$(fmv .claude/agents/qa.md model) $(jq -r '.models.phases.qa' .oomm/config.json)"
O models class phase:qa deep >/dev/null
t "models class phase:qa" "deep light" "$(jq -r '.models.phases.qa' .oomm/config.json) $(jq -r '.models.agents.qa' .oomm/config.json)"
t "models class: wrong kind refused" 1 "$(O models class skill:qa deep >/dev/null 2>&1; echo $?)"
# review 2, finding 2: a config that can't be written is an error, and nothing is left behind
cp .oomm/config.json "$W/mcfg"; echo '{bad' > .oomm/config.json
t "models routing on broken config fails" "1 no" "$(O models routing off >/dev/null 2>&1; echo $?) $([ -e .oomm/config.json.tmp ] && echo yes || echo no)"
cp "$W/mcfg" .oomm/config.json
# routing off/advise and the per-item hints (review 2, findings 4, 5 and 8)
sedi 's/^phase:.*/phase: spec/' docs/work/F-1/work.md
t "hook: spec is deep work" 1 "$(hints | grep -c 'Model: F-1 spec is deep work; have the author subagent')"
O models routing off >/dev/null
t "routing off: no model lines" "" "$(fmv .claude/skills/oomm-spec/SKILL.md model)$(fmv .claude/agents/author.md model)$(grep -h '^model' .codex/agents/*.toml)"
t "routing off: no hint at a deep phase" 0 "$(hints | grep -c .)"
O models routing advise >/dev/null
t "advise: deep says how to switch" 1 "$(hints | grep -c 'F-1 spec is deep work; if you run on a lighter model')"
sedi 's/^phase:.*/phase: monitor/' docs/work/F-1/work.md
t "advise: light hint names no subagent" "1 0" "$(hints | grep -c 'monitor is light work') $(hints | grep -c runner)"
O models routing auto >/dev/null
t "auto: light hint uses runner" 1 "$(hints | grep -c 'F-1 monitor is light work; use the runner subagent')"
O new F-9 feature "Second item on this branch" >/dev/null; sedi 's/^phase:.*/phase: plan/' docs/work/F-9/work.md
t "hint for every active item" 2 "$(hints | grep -cE 'F-1 monitor|F-9 plan')"
rm -rf docs/work/F-9
sedi 's/^phase:.*/phase: implement/' docs/work/F-1/work.md
t "hook: no hint for standard work" 0 "$(hints | grep -c .)"
t "hook: bug points to investigator" 1 "$(O route 'the export crashes with a null error' | grep -c investigator)"
t "tools check after model changes" 0 "$(O tools check >/dev/null 2>&1; echo $?)"
# review 2, finding 7: validate checks model names and effort values
jq '.models.phases.spec = "huge"' "$W/mcfg" > .oomm/config.json
t "validate rejects unknown class" 1 "$(O validate >/dev/null 2>&1; echo $?)"
jq '.models.effort.deep = "hgh"' "$W/mcfg" > .oomm/config.json
t "validate rejects bad effort" 1 "$(O validate 2>&1 | grep -c 'models.effort.deep')"
jq '.models.tools.claude.huge = "opus"' "$W/mcfg" > .oomm/config.json
t "validate rejects bad tool class" 1 "$(O validate 2>&1 | grep -c 'models.tools.claude.huge')"
jq '.models.tools.codex.deep = "gpt 6"' "$W/mcfg" > .oomm/config.json
t "validate rejects bad model name" 1 "$(O validate 2>&1 | grep -c 'models.tools.codex.deep')"
cp "$W/mcfg" .oomm/config.json
t "validate passes again" 0 "$(O validate >/dev/null 2>&1; echo $?)"
finish tools
