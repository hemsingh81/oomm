#!/usr/bin/env bash
# install.sh: merging into a repository that has its own AGENTS.md, CLAUDE.md and settings; upgrade.
# Usage: bash tests/install.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
N=$NEWSETUP; R=$W/repo
mkdir -p "$R"; cd "$R" || exit 1; git init -q -b main; git config user.name A; git config user.email a@x.io
printf '# Our agent rules\nUse pnpm.\n' > AGENTS.md
printf '# Claude notes\nBe brief.\n' > CLAUDE.md
mkdir -p .claude; echo '{"permissions":{"allow":["Bash(pnpm test)"]}}' > .claude/settings.json
printf '*.png binary\n' > .gitattributes
mkdir -p src; echo x > src/a.js; git add -A; git commit -qm init
# review finding 1: run from an AI session whose project is another repository
O2=$W/other; mkdir -p "$O2"; git -C "$O2" init -q
out=$(CLAUDE_PROJECT_DIR="$O2" $B "$N/install.sh" "$R" --tools claude,copilot,codex 2>&1); rc=$?
t "session's own project untouched" "|0" "$(git -C "$O2" config core.hooksPath)|$(find "$O2" -mindepth 1 -maxdepth 1 ! -name .git | wc -l | tr -d ' ')"
t "install exit 0" 0 "$rc"
t "own AGENTS.md kept on top" "# Our agent rules" "$(head -1 AGENTS.md)"
t "oomm added to AGENTS.md" 1 "$(grep -c '^# Oomm: how this team works' AGENTS.md)"
t "process reference installed" 1 "$(grep -c '^## After merge' .oomm/PROCESS.md)"
t "AGENTS.md stays short (under 2,300 words)" 1 "$(wc -w <"$TEMPLATE/AGENTS.md" | awk '{print ($1 < 2300)}')"
t "every *Section* AGENTS.md names exists" "" "$(grep -o '\*[A-Z][A-Za-z :]*\*' "$TEMPLATE/AGENTS.md" | tr -d '*' | grep -vx Section | sort -u | while IFS= read -r h; do grep -qE "^#+ $h([ :]|$)|^- \*\*$h:" "$TEMPLATE/AGENTS.md" "$TEMPLATE/.oomm/PROCESS.md" "$TEMPLATE"/docs/work/_templates/*.md || grep -qF "**$h" "$TEMPLATE/AGENTS.md" || echo "$h"; done | tr '\n' ' ')"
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
jq '.project.name = "kept" | del(.knowledge.types) | del(.models.tools.devin) | .models.routing = "advise" | del(.process.tiers.spike) | del(.tracker)' .oomm/config.json > c && mv c .oomm/config.json
echo "custom" > docs/product/overview.md
printf '\n## After Oomm\nmore rules\n' >> AGENTS.md
echo "# old engine" >> .oomm/lib.sh
echo "Also check SQL indexes." > .oomm/custom/oomm-review.md
sedi 's/^# Oomm: how this team works (mandatory)$/# Oomm: OLD HEADING/' AGENTS.md
out=$($B "$N/install.sh" "$R" --upgrade 2>&1); rc=$?
t "upgrade exit 0" 0 "$rc"
t "upgrade keeps settings" "kept advise" "$(jq -r .project.name .oomm/config.json) $(jq -r .models.routing .oomm/config.json)"
t "upgrade adds missing settings" "opus true" "$(jq -r .models.tools.devin.deep .oomm/config.json) $(jq 'has("tracker")' .oomm/config.json)"
t "upgrade adds knowledge.types" adr "$(jq -r '.knowledge.types | keys[0]' .oomm/config.json)"
t "upgrade keeps a removed tier removed" false "$(jq '.process.tiers | has("spike")' .oomm/config.json)"
t "upgrade leaves no temp file" no "$([ -e .oomm/config.json.oomm ] && echo yes || echo no)"
t "engine replaced" 0 "$(grep -c '# old engine' .oomm/lib.sh)"
t "upgrade keeps the team's skill additions" "Also check SQL indexes." "$(cat .oomm/custom/oomm-review.md)"
t "config kept" kept "$(jq -r .project.name .oomm/config.json)"
t "docs kept" custom "$(cat docs/product/overview.md)"
t "AGENTS.md process replaced" "0 1" "$(grep -c 'OLD HEADING' AGENTS.md) $(grep -c '^# Oomm: how this team works' AGENTS.md)"
t "AGENTS.md own parts kept" "1 1" "$(grep -c 'Use pnpm.' AGENTS.md) $(grep -c 'more rules' AGENTS.md)"
t "tool choice kept" "yes no" "$([ -f .codex/hooks.json ] && echo yes || echo no) $([ -d .gemini ] && echo yes || echo no)"
t "upgrade without install refused" 1 "$(mkdir -p "$R-empty"; git -C "$R-empty" init -q; $B "$N/install.sh" "$R-empty" --upgrade >/dev/null 2>&1; echo $?)"
jq '.oomm_version = 99' .oomm/config.json > c && mv c .oomm/config.json
t "upgrade won't downgrade the settings format" 1 "$($B "$N/install.sh" "$R" --upgrade 2>&1 | grep -c 'newer than this Oomm release')"
jq '.oomm_version = 1' .oomm/config.json > c && mv c .oomm/config.json
t "not the top level refused" 1 "$($B "$N/install.sh" "$R/src" >/dev/null 2>&1; echo $?)"
# a repository reached through a symlink (macOS mktemp gives /var/folders/…, really /private/var/folders/…)
mkdir -p "$W/real/sl"; git -C "$W/real/sl" init -q -b main; ln -s "$W/real" "$W/linked"
t "installs through a symlinked path" "0 yes" "$(cd "$W/linked/sl" && $B "$N/install.sh" . --tools claude >/dev/null 2>&1; echo "$? $([ -f "$W/real/sl/.oomm/oomm.sh" ] && echo yes)")"
t "a subfolder through a symlink is still refused" 1 "$(mkdir -p "$W/real/sl/sub"; cd "$W/linked/sl" && $B "$N/install.sh" sub 2>&1 | grep -c "give the repository's top-level folder")"
# ---------- versions, one-command install, upgrade and update notices (a fake GitHub over file://)
V=$(tr -d ' \n' <"$TEMPLATE/.oomm/VERSION")
t "VERSION installed" "$V" "$(cat .oomm/VERSION)"
t "installer copied into the project" 0 "$(cmp -s "$N/install.sh" .oomm/install.sh; echo $?)"
t "changelog has a section for VERSION" 1 "$(grep -c "^## v$V (" "$N/CHANGELOG.md")"
t "version command" "Oomm v$V" "$($B .oomm/oomm.sh version)"
t "package.json has the same version" "$V" "$(jq -r .version "$N/package.json")"
if command -v node >/dev/null; then   # the npx entry point: no path means the current folder
  NP=$W/npx; mkdir -p "$NP"; git -C "$NP" init -q -b main
  t "npx entry point installs into the current folder" "0 claude" "$(cd "$NP" && node "$N/bin/oomm.js" --tools claude >/dev/null 2>&1; echo "$? $(jq -r '.tools.enabled | join(",")' "$NP/.oomm/config.json" 2>/dev/null)")"
fi
t "offline: doctor shows the version" 1 "$($B .oomm/oomm.sh doctor 2>/dev/null | grep -c "✔ Oomm v$V")"
GH=$W/gh; R9=$W/rel/oomm-9.9.9; mkdir -p "$GH/archive/refs/tags" "$R9"
cp -R "$N/install.sh" "$N/template" "$R9/"; echo 9.9.9 >"$R9/template/.oomm/VERSION"
{ printf '# Changelog\n\n## v9.9.9 (2030-01-01)\n\n- Something new.\n\n'; sed -n '/^## /,$p' "$N/CHANGELOG.md"; } >"$R9/CHANGELOG.md"
(cd "$W/rel" && tar -czf "$GH/archive/refs/tags/v9.9.9.tar.gz" oomm-9.9.9)
# A release as the release workflow publishes it: the archive and its SHA256SUMS
D=$GH/releases/download/v9.9.9; mkdir -p "$D"; cp "$GH/archive/refs/tags/v9.9.9.tar.gz" "$D/oomm-v9.9.9.tar.gz"
(cd "$D" && if command -v sha256sum >/dev/null; then sha256sum oomm-v9.9.9.tar.gz; else shasum -a 256 oomm-v9.9.9.tar.gz; fi) >"$D/SHA256SUMS"
# integrity: a tampered archive, a release without checksums, and the explicit escape hatch for old releases
cp "$D/oomm-v9.9.9.tar.gz" "$W/good.tgz"; printf 'x' >>"$D/oomm-v9.9.9.tar.gz"
out=$(OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade v9.9.9 2>&1); rc=$?
t "integrity: a tampered archive is refused" "1 1 $V" "$rc $(echo "$out" | grep -c "doesn't match the SHA-256") $(cat .oomm/VERSION)"
cp "$W/good.tgz" "$D/oomm-v9.9.9.tar.gz"; mv "$D/SHA256SUMS" "$W/sums"
out=$(OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade v9.9.9 2>&1); rc=$?
t "integrity: a release without checksums is refused" "1 1 $V" "$rc $(echo "$out" | grep -c 'install only with OOMM_ALLOW_UNVERIFIED=1') $(cat .oomm/VERSION)"
mv "$D" "$W/dl"
out=$(OOMM_ALLOW_UNVERIFIED=1 OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade v9.9.9 2>&1); rc=$?
t "integrity: OOMM_ALLOW_UNVERIFIED installs an old release, with a warning" "0 1 9.9.9" "$rc $(echo "$out" | grep -c 'WARNING: v9.9.9 has no checksums') $(cat .oomm/VERSION)"
t "integrity: OOMM_REQUIRE_ATTESTATION refuses what gh can't verify" 1 "$(OOMM_REQUIRE_ATTESTATION=1 OOMM_ALLOW_UNVERIFIED=1 OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade v9.9.9 2>&1 | grep -c "couldn't verify the attestation")"
mv "$W/dl" "$D"; mv "$W/sums" "$D/SHA256SUMS"
jq '.oomm_version = 1' .oomm/config.json >c && mv c .oomm/config.json; echo "$V" >.oomm/VERSION
out=$(OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade v9.9.9 2>&1); rc=$?
t "integrity: a matching archive is checked and installed" 1 "$(echo "$out" | grep -c "Checked oomm-v9.9.9.tar.gz: its SHA-256 matches")"
t "upgrade command exit 0" 0 "$rc"
t "upgrade: release installed" "9.9.9 0" "$(cat .oomm/VERSION) $(cmp -s "$R9/install.sh" .oomm/install.sh; echo $?)"
t "upgrade: changelog since the installed version" "1 0" "$(echo "$out" | grep -c 'Something new') $(echo "$out" | grep -c 'The first release')"
t "upgrade: says to review and commit" 1 "$(echo "$out" | grep -c 'Upgrade Oomm to v9.9.9')"
t "upgrade keeps config again" kept "$(jq -r .project.name .oomm/config.json)"
t "upgrade: missing release refused" 1 "$(OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade v8.0.0 >/dev/null 2>&1; echo $?)"
t "upgrade: malformed version refused" 1 "$(OOMM_REPO="file://$GH" $B .oomm/oomm.sh upgrade ../x >/dev/null 2>&1; echo $?)"
P=$W/piped; mkdir -p "$P"; git -C "$P" init -q -b main
out=$(cd "$P" && OOMM_REPO="file://$GH" OOMM_VERSION=9.9.9 $B -s -- . --tools claude <"$N/install.sh" 2>&1); rc=$?
t "piped install exit 0" 0 "$rc"
t "piped install: release installed" "9.9.9 yes" "$(cat "$P/.oomm/VERSION") $([ -f "$P/.oomm/install.sh" ] && echo yes)"
t "piped install: missing release refused" 1 "$(cd "$P" && OOMM_REPO="file://$GH" OOMM_VERSION=v8.0.0 $B -s -- . <"$N/install.sh" >/dev/null 2>&1; echo $?)"
mkdir -p "$W/fakebin"; printf '#!/bin/sh\nprintf "https://github.com/x/oomm/releases/tag/%%s" "$FAKE_LATEST"\n' >"$W/fakebin/curl"; chmod +x "$W/fakebin/curl"
chk() { FAKE_LATEST=$1 PATH="$W/fakebin:$PATH" $B .oomm/oomm.sh upgrade --check; }
t "notice: newer release" 1 "$(chk v9.10.0 | grep -c "Oomm v9.10.0 is available (you have v9.9.9)")"
t "notice: same or older release" "" "$(chk v9.9.9)$(chk v9.8.20)"
t "notice: not a version" "" "$(chk releases)"
t "doctor shows the notice" 1 "$(FAKE_LATEST=v10.0.0 PATH="$W/fakebin:$PATH" $B .oomm/oomm.sh doctor 2>/dev/null | grep -c '⚠ Oomm v10.0.0 is available')"
jq '.updates.check = false' .oomm/config.json >c && mv c .oomm/config.json
t "updates.check false: no notice" "" "$(chk v10.0.0)"
finish install
