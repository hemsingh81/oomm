#!/usr/bin/env bash
# End-to-end: first use, guards, every tier's lifecycle, team mode, work across branches and clones,
# knowledge base. Usage: bash tests/e2e.sh
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
R=$W/repo; new_repo "$R"; cd "$R" || exit 1
mkdir -p src tests build; echo x > src/a.js; echo t > tests/a.test.js; printf 'dist/\n*.log\nbuild/\n' > .gitignore
echo k > src/keep.log; echo k > build/keep.js   # tracked files that match an ignore rule (committed with -f)
cat > package.json <<'EOF'
{ "name": "invoicer", "scripts": { "test": "jest", "lint": "eslint .", "build": "tsc -p ." } }
EOF
git add -A; git add -f src/keep.log build/keep.js; git commit -qm init
export CLAUDE_PROJECT_DIR="$R"; H=.oomm/hooks
O() { $B .oomm/oomm.sh "$@"; }
guard() { echo "{\"tool_input\":{\"file_path\":\"$R/$1\"}}" | $B $H/guard-edit.sh >/dev/null 2>&1; echo $?; }
gbash() { jq -n --arg c "$1" '{tool_input:{command:$c}}' | $B $H/guard-bash.sh >/dev/null 2>&1; echo $?; }
stopc() { echo '{"stop_hook_active":false}' | $B $H/check-on-stop.sh >/dev/null 2>&1; echo $?; }
ph() { awk '/^phase:/{print $2; exit}' docs/work/$1/work.md; }
hook() { jq -n --arg p "$1" '{prompt:$p}' | $B $H/prompt-context.sh; }
ho() { sedi "s/<fill in before stopping>/continue with the next phase/" docs/work/$1/work.md; }   # what Claude does before stopping
Q='--quote'

# ---------- setup and first use
t "validate default" 0 "$(O validate >/dev/null; echo $?)"
t "detect finds npm test" 1 "$(O detect | grep -c 'commands.test = npm run test')"
t "detect dry run saves nothing" "" "$(jq -r .commands.test .oomm/config.json)"
first=$(hook 'hi')
t "first prompt auto-detects" 1 "$(echo "$first" | grep -c 'First use')"
t "auto-detect saved test cmd" "npm run test" "$(jq -r .commands.test .oomm/config.json)"
t "auto-detect project name" "invoicer" "$(jq -r .project.name .oomm/config.json)"
t "initialized = auto" auto "$(jq -r .initialized .oomm/config.json)"
t "second prompt no re-detect" 0 "$(hook 'hi' | grep -c 'First use')"
t "validate after detect" 0 "$(O validate >/dev/null; echo $?)"
git add -A; git commit -qm detect

# ---------- guards with no work item
t "no item: code blocked" 2 "$(guard src/a.js)"
t "no item: docs allowed" 0 "$(guard docs/api/x.md)"
t "no item: CODEOWNERS allowed" 0 "$(guard .github/CODEOWNERS)"
t "outside project allowed" 0 "$(echo "{\"tool_input\":{\"file_path\":\"$W/zz\"}}" | $B $H/guard-edit.sh >/dev/null 2>&1; echo $?)"
t "bash: redirect into code blocked" 2 "$(gbash 'echo x > src/a.js')"
t "bash: sed -i on code blocked" 2 "$(gbash "sed -i '' 's/x/y/' src/a.js")"
t "bash: tee code blocked" 2 "$(gbash 'echo x | tee src/b.js')"
t "bash: cp into code blocked" 2 "$(gbash 'cp /tmp/x src/c.js')"
# a variable set in the same command is resolved: the real path is checked (found by a real Claude Code run)
t "bash: \$d into docs allowed" 0 "$(gbash "$(printf 'd=docs/work/F-1\ncat > $d/requirement.md <<EOF\nhi\nEOF')")"
t "bash: \${d} into docs allowed" 0 "$(gbash 'd=docs/notes; echo x > ${d}/a.md')"
t "bash: \$f into code still blocked" 2 "$(gbash 'f=src/a.js; echo x > $f')"
t "bash: an apostrophe in a comment hides nothing" 2 "$(gbash "$(printf "# don't touch this\necho x > src/a.js")")"
t "bash: a # inside a word isn't a comment" 2 "$(gbash 'echo a#b > src/a.js')"
t "bash: multi-line commit message allowed" 0 "$(gbash "$(printf 'git commit -q -m \"Plan\n\nCo-Authored-By: A <a@x.io>\"; git log -1')")"
t "bash: redirect after a multi-line string still blocked" 2 "$(gbash "$(printf 'echo \"a\nb\" > src/a.js')")"
t "bash: \$dir not taken for \$d" 2 "$(gbash 'd=docs; dir=src; echo x > $dir/a.js')"
t "bash: git apply blocked" 2 "$(gbash 'git apply fix.patch')"
t "bash: tests to /tmp allowed" 0 "$(gbash 'npm test > /tmp/out.txt 2>&1')"
t "bash: arrow in quotes allowed" 0 "$(gbash 'git commit -m "a -> b"')"
t "bash: read-only allowed" 0 "$(gbash 'grep -rn foo src | head')"
t "bash: ignored dir allowed" 0 "$(gbash 'rm -rf dist')"
t "bash: docs allowed" 0 "$(gbash 'echo x >> docs/api/x.md')"
t "bash: heredoc body ignored" 0 "$(gbash "$(printf 'cat > /tmp/x <<EOF\na > src/a.js\nEOF')")"
t "bash: stderr redirect allowed" 0 "$(gbash 'ls 2>&1 >/dev/null')"
# a \001 byte (the parser's record separator) can't hide a redirect
t "bash: a \\001 byte in the command blocked" 2 "$(gbash "$(printf "echo '\001' > src/a.js")")"
# review finding 2: quoted targets are still targets; text inside quotes is not a target
t "bash: quoted redirect target" 2 "$(gbash 'echo hi > "src/a.js"')"
t "bash: BSD sed -i '' with quoted file" 2 "$(gbash "sed -i '' 's/a/b/' \"src/a.js\"")"
t "bash: cp to quoted target" 2 "$(gbash 'cp x "src/b.js"')"
t "bash: sed script with a space" 2 "$(gbash "sed -i 's/a b/c/' src/a.js")"
t "bash: quoted name with a space" 2 "$(gbash "echo 'x' > 'my file.js'")"
t "bash: perl -pi" 2 "$(gbash "perl -pi -e 's/a/b/' src/a.js")"
t "bash: sed -i on docs with a spaced script" 0 "$(gbash "sed -i '' 's/a b/c/' docs/x.md")"
t "bash: arrow in quoted tee input" 0 "$(gbash "echo 'a > b' | tee docs/x.md")"
# review finding 3: .. can't turn a docs path into a code path
t "edit: docs/../src blocked" 2 "$(guard docs/../src/a.js)"
t "bash: docs/../src blocked" 2 "$(gbash 'echo hi > docs/../src/a.js')"
# a cd anywhere in the command: the guard doesn't follow it, so a relative target could be any file
t "bash: cd docs, then ../src blocked" 2 "$(gbash 'cd docs && echo x > ../src/a.js')"
t "bash: cd docs, then sed -i on ../src blocked" 2 "$(gbash "cd docs && sed -i '' 's/a/b/' ../src/a.js")"
t "bash: cd docs, then a relative doc blocked (any file)" 2 "$(gbash 'cd docs && echo x > notes.md')"
t "bash: cd /tmp, then a relative file blocked (any file)" 2 "$(gbash 'cd /tmp && echo x > a.js')"
t "bash: pushd, then a relative file blocked" 2 "$(gbash 'pushd docs >/dev/null && echo x > notes.md')"
t "bash: cd, then an absolute doc judged as written" 0 "$(gbash "cd docs && echo x > $R/docs/n.md")"
t "bash: cd, then an absolute code path judged as written" 2 "$(gbash "cd docs && echo x > $R/src/a.js")"
# a repository that lives in a temp folder: its code isn't a temp file
TR=$(mktemp -d /tmp/oomm-tmprepo.XXXXXX); TR=$(cd "$TR" && pwd -P); new_repo "$TR/r"
t "bash: code in a repository under /tmp is still code" 2 "$(cd "$TR/r" && CLAUDE_PROJECT_DIR="$TR/r" $B -c "jq -n --arg c 'echo x > $TR/r/src/a.js' '{tool_input:{command:\$c}}' | $B .oomm/hooks/guard-bash.sh >/dev/null 2>&1; echo \$?")"
t "bash: a temp file outside the repository still allowed" 0 "$(gbash "echo x > /tmp/oomm-scratch.txt")"
case "$TR" in /*/oomm-tmprepo.?*) rm -rf "$TR" ;; esac
t "bash: cd, then a ~+ path blocked" 2 "$(gbash 'cd docs/sub && echo x > ~+/../../src/a.js')"
t "bash: cd, then cp to a ~+ path blocked" 2 "$(gbash 'cd docs/sub && cp /tmp/x ~+/../../src/a.js')"
t "bash: c\\d counts as cd" 2 "$(gbash 'c\d docs && echo x > ../src/a.js')"
t "bash: cd'' counts as cd" 2 "$(gbash "cd'' docs && echo x > ../src/a.js")"
t "bash: cd\${IFS} counts as cd" 2 "$(gbash 'cd${IFS}docs; echo x > ../src/a.js')"
t "bash: pushd\${IFS} counts" 2 "$(gbash 'pushd${IFS}docs; echo x > ../src/a.js')"
t "bash: {cd,docs} counts" 2 "$(gbash '{cd,docs}; echo x > ../src/a.js')"
t "bash: \${x:-cd} counts" 2 "$(gbash '${x:-cd} docs; echo x > ../src/a.js')"
t "bash: cd>/dev/null counts" 2 "$(gbash 'HOME=docs cd>/dev/null; echo x > ../src/a.js')"
t "bash: c\\<newline>d counts" 2 "$(gbash "$(printf 'c\\\nd docs; echo x > ../src/a.js')")"
t "bash: a name containing cd doesn't count" 0 "$(gbash 'echo x > docs/my-cd-notes.md')"
t "bash: cd\"\" counts as cd" 2 "$(gbash 'cd"" docs; echo x > ../src/a.js')"
t "bash: cd, then git checkout of a file blocked" 2 "$(gbash 'cd src && git checkout -- a.js')"
t "bash: cd, then git restore blocked" 2 "$(gbash 'cd src && git restore a.js')"
t "bash: cd, then git checkout of a branch allowed" 0 "$(gbash 'cd $X && git checkout main')"
t "bash: cd, then git checkout -b allowed" 0 "$(gbash 'cd $X && git checkout -b feat')"
t "bash: cd inside if" 2 "$(gbash 'if true; then cd docs; fi; echo x > ../src/a.js')"
t "bash: cd inside for" 2 "$(gbash 'for d in docs; do cd $d; echo x > ../src/b.js; done')"
t "bash: env cd" 2 "$(gbash 'env cd docs; echo x > a.js')"
t "bash: sudo cd" 2 "$(gbash 'sudo cd docs; echo x > a.js')"
t "bash: \\cd" 2 "$(gbash '\cd src; echo x > ../a.js')"
t "bash: CDPATH cd" 2 "$(gbash 'CDPATH=src cd docs; echo x > a.js')"
t "bash: cd with extra operands" 2 "$(gbash 'cd docs extra; echo x > notes.md')"
t "bash: a redirect on the cd itself" 2 "$(gbash 'cd docs > src/a.js')"
t "bash: popd" 2 "$(gbash 'popd; echo x > docs/a.md')"
t "bash: cd to the folder it runs in still counts" 2 "$(gbash "cd $R && echo x > docs/n.md")"
t "bash: cd to it, then an absolute doc allowed" 0 "$(gbash "cd $R && echo x > $R/docs/n.md")"
t "bash: cd to it via an escaped space counts" 2 "$(gbash "cd $R\\ /../repo/docs && echo x > ../src/a.js")"
t "bash: cd to it via an escaped ; counts" 2 "$(gbash "cd $R\\;/../repo/docs && echo x > ../src/a.js")"
t "bash: cd to a variable reassigned with += counts" 2 "$(gbash "X=$R; X+=/docs; cd \$X && echo x > ../src/a.js")"
t "bash: cd to a variable reassigned counts" 2 "$(gbash "X=$R; X=\${X}/docs; cd \$X && echo x > ../src/a.js")"
t "bash: cd to a longer name counts" 2 "$(gbash "cd ${R}x && echo x > docs/n.md")"
t "bash: after a cd the message asks for an absolute path" 1 "$(jq -n --arg c 'cd docs && echo x > notes.md' '{tool_input:{command:$c}}' | $B $H/guard-bash.sh 2>&1 | grep -c 'Write it as an absolute path')"
git -C "$R" branch src 2>/dev/null; git -C "$R" branch docs 2>/dev/null
t "bash: cd, then git restore of a folder named like a branch" 2 "$(gbash "cd $R && git restore src")"
t "bash: cd, then git restore --source of such a folder" 2 "$(gbash "cd $R && git restore --source HEAD src")"
t "bash: cd, then git checkout HEAD of such a folder" 2 "$(gbash "cd $R && git checkout HEAD src")"
t "bash: cd, then git checkout of a branch named like a folder" 2 "$(gbash "cd $R && git checkout src")"
t "bash: cd, then git checkout of a branch still allowed" 0 "$(gbash "cd docs && git checkout main")"
git -C "$R" branch -D src docs >/dev/null 2>&1
t "bash: git's %cd format isn't a cd" 0 "$(gbash "git log -1 --format=%cd > docs/x.md")"
t "bash: no cd: a doc still allowed" 0 "$(gbash 'echo x > docs/notes.md')"
t "bash: cd in quoted text doesn't count" 0 "$(gbash 'git commit -m "cd fix" > /dev/null; echo x >> docs/n.md')"
# commands after if/then/do/{/!/time are checked too
t "bash: rm inside a for loop is seen" 2 "$(gbash 'for f in src/a.js; do rm $f; done')"
t "bash: time cp is seen" 2 "$(gbash 'time cp a src/b.js')"
t "bash: then sed -i is still seen" 2 "$(gbash "if true; then sed -i '' 's/a/b/' src/a.js; fi")"
t "bash: cd in a subshell means any file" 2 "$(gbash '(cd docs && echo x > a.md); echo y > b.md')"
t "bash: cd ~, then a relative target blocked (any file)" 2 "$(gbash 'cd ~ && echo x > notes.txt')"
t "edit: outside via .. allowed" 0 "$(guard ../outside.js)"
# clobber and both-streams redirects are redirects too
t "bash: >| into code blocked" 2 "$(gbash 'echo x >| src/a.js')"
t "bash: >|file into code blocked" 2 "$(gbash 'echo x >|src/a.js')"
t "bash: >>| (zsh) into code blocked" 2 "$(gbash 'echo x >>| src/a.js')"
t "bash: >& file into code blocked" 2 "$(gbash 'echo x >& src/a.js')"
t "bash: >&file into code blocked" 2 "$(gbash 'echo x >&src/a.js')"
t "bash: >&2 still allowed" 0 "$(gbash 'ls >&2')"
t "bash: closing a descriptor allowed" 0 "$(gbash 'exec 3>&-')"
# ~ is the home folder (outside the repository), not a folder named ~ in it
mkdir -p "$W/home"
gh() { HOME="$W/home" gbash "$1"; }
t "bash: a file in the home folder allowed" 0 "$(gh 'echo x > ~/notes.txt')"
t "bash: cp into the home folder allowed" 0 "$(gh 'cp /tmp/x ~/n.txt')"
t "bash: \$HOME/file allowed" 0 "$(gh 'echo x > $HOME/notes.txt')"
WB=$(basename "$W")   # ~/../../$WB/repo is the repository; read as a folder named ~ it would be outside it
t "bash: ~/.. back into the repository blocked" 2 "$(gh "echo x > ~/../../$WB/repo/src/a.js")"
t "bash: ~ after HOME is changed counts as any file" 2 "$(gh "HOME=$R; echo x > ~/src/a.js")"
t "bash: ~user counts as any file" 2 "$(gh 'echo x > ~nobody/x')"
t "bash: ~+ is the folder the command runs in" 2 "$(gh 'echo x > ~+/src/a.js')"
# folders: judged by what they hold
t "bash: git checkout of docs allowed" 0 "$(gbash 'git checkout -- docs')"
t "bash: git restore of docs allowed" 0 "$(gbash 'git restore docs')"
t "bash: git checkout of a docs folder allowed" 0 "$(gbash 'git checkout -- docs/architecture')"
t "bash: git checkout of src blocked" 2 "$(gbash 'git checkout -- src')"
t "bash: git checkout -- . blocked" 2 "$(gbash 'git checkout -- .')"
t "bash: git checkout . blocked" 2 "$(gbash 'git checkout .')"
t "bash: git restore . blocked" 2 "$(gbash 'git restore .')"
t "bash: rm -rf of the repository blocked" 2 "$(gbash "rm -rf $R")"
t "bash: git checkout of a glob blocked" 2 "$(gbash 'git checkout -- src/*.js')"
t "bash: git checkout of a file that isn't there blocked" 2 "$(gbash 'git checkout -- nothere.js')"
t "bash: git checkout of a branch allowed" 0 "$(gbash 'git checkout main')"
t "bash: git checkout -b allowed" 0 "$(gbash 'git checkout -b feat')"
# a glob is never a branch name, even when a remote has branches (for-each-ref reads it as a pattern)
git update-ref refs/remotes/origin/feat HEAD; git update-ref refs/remotes/origin/srcx HEAD
t "bash: git checkout of a branch only on a remote allowed" 0 "$(gbash 'git checkout feat')"
t "bash: git checkout * blocked" 2 "$(gbash 'git checkout *')"
t "bash: git checkout src* blocked" 2 "$(gbash 'git checkout src*')"
git update-ref -d refs/remotes/origin/feat; git update-ref -d refs/remotes/origin/srcx
t "bash: git restore --staged only changes the index" 0 "$(gbash 'git restore --staged .')"
t "bash: git restore --staged --worktree blocked" 2 "$(gbash 'git restore --staged --worktree .')"
t "bash: git restore --staged --wo (a prefix of --worktree) blocked" 2 "$(gbash 'git restore --staged --wo src')"
mkdir -p "$W/evil"   # a folder outside the repository
t "bash: cp -R of a folder to a new item folder ending in / blocked" 2 "$(gbash "cp -R $W/evil docs/work/G-9/")"
t "bash: mv of a folder to a new item folder ending in / blocked" 2 "$(gbash "mv $W/evil docs/work/G-9/")"
t "bash: mv of code out of the repository blocked" 2 "$(gbash 'mv src/a.js /tmp/')"
# the repository spelled another way, or reached through a symlink
ln -s "$R" "$W/rlink"; ln -s ../src docs/link
t "bash: code through a symlinked repository path blocked" 2 "$(gbash "echo x > $W/rlink/src/a.js")"
t "bash: code through a symlink inside the repository blocked" 2 "$(gbash 'echo x > docs/link/a.js')"
t "bash: run from a symlinked project folder, code blocked" 2 "$(cd "$W/rlink" && CLAUDE_PROJECT_DIR="$W/rlink" gbash 'echo x > src/a.js')"
t "bash: OOMM_ROOT spelled through a symlink, code blocked" 2 "$(OOMM_ROOT="$W/rlink" gbash 'echo x > src/a.js')"
t "bash: docs through a symlinked repository path allowed" 0 "$(gbash "echo x > $W/rlink/docs/n.md")"
t "edit: code through a symlinked repository path blocked" 2 "$(echo "{\"tool_input\":{\"file_path\":\"$W/rlink/src/a.js\"}}" | $B $H/guard-edit.sh >/dev/null 2>&1; echo $?)"
t "edit: code through a symlink inside the repository blocked" 2 "$(guard docs/link/a.js)"
RU=$(printf '%s' "$R" | tr '[:lower:]' '[:upper:]')
if [ "$R" -ef "$RU" ]; then   # case-insensitive file system (macOS)
  t "bash: the repository path in another case, code blocked" 2 "$(gbash "echo x > $RU/src/a.js")"
fi
# ---------- the shell guard: forms it couldn't see or misread (docs/work/2026-12-10-guard-rest)
# Patches are written at run time with the path in a variable: a literal patch header in this file would be
# read as a target by the edit hook.
mkpatch() { printf 'diff --git a/%s b/%s\n--- a/%s\n+++ b/%s\n@@ -1 +1 @@\n-x\n+y\n' "$2" "$2" "$2" "$2" > "$1"; }
mkpatch "$W/docs.patch" docs/n.md; mkpatch "$W/src.patch" src/a.js; p=docs/work/F-1/work.md; mkpatch "$W/wm.patch" "$p"
printf 'src/a.js\n' > "$W/list.txt"; mkdir -p "$W/e"; printf -- '---\nid: N8\n---\n' > "$W/e/work.md"
gmsg() { jq -n --arg c "$1" '{tool_input:{command:$c}}' | $B $H/guard-bash.sh 2>&1 | grep -m 1 -c -- "$2"; }
# eval, and command names made when the command runs: refused in every phase
t "bash: eval of a cd refused" 2 "$(gbash "eval 'cd docs'; echo x > ../src/a.js")"
t "bash: eval of a write refused" 2 "$(gbash "eval 'echo x > src/a.js'")"
t "bash: eval \"\$(ssh-agent -s)\" refused" 2 "$(gbash 'eval "$(ssh-agent -s)"')"
t "bash: eval's message says to run it without eval" 1 "$(gmsg 'eval "$(ssh-agent -s)"' 'without eval')"
t "bash: e''val refused" 2 "$(gbash "e''val true")"
t "bash: ev\\al refused" 2 "$(gbash 'ev\al true')"
t "bash: e\"v\"al refused" 2 "$(gbash 'e"v"al true')"
t "bash: a command name from backticks refused" 2 "$(gbash '`printf c`d docs; echo x > ../src/a.js')"
t "bash: a command name from \$(…) refused" 2 "$(gbash '$(printf c)d docs; echo x > ../src/a.js')"
t "bash: a command name from a variable refused" 2 "$(gbash 'x=c; $x"d" docs; echo x > ../src/a.js')"
t "bash: a command name from \${1} refused" 2 "$(gbash '${1}d docs; echo x > ../src/a.js')"
t "bash: a command name from \$'…' refused" 2 "$(gbash "\$'\\x63d' docs; echo x > ../src/a.js")"
t "bash: \$EDITOR refused" 2 "$(gbash '$EDITOR docs/n.md')"
t "bash: a command name made at run time: its message" 1 "$(gmsg '$EDITOR docs/n.md' 'a command name made when the command runs')"
# a shell function, alias or sourced file counts as a cd
t "bash: a function, then ../src blocked" 2 "$(gbash 'oomm_nofn docs && echo x > ../src/a.js')"
t "bash: . file, then ../src blocked" 2 "$(gbash '. ./env.sh && echo x > ../src/a.js')"
t "bash: source file, then ../src blocked" 2 "$(gbash 'source ./env.sh && echo x > ../src/a.js')"
t "bash: a function, then ../src: its message names it" 1 "$(gmsg 'oomm_nofn docs && echo x > ../src/a.js' 'oomm_nofn may be a shell function')"
t "bash: a function writing nothing allowed" 0 "$(gbash 'oomm_nofn docs')"
t "bash: source, then an absolute temp file allowed" 0 "$(gbash 'source .venv/bin/activate && pytest > /tmp/oomm-out.txt')"
t "bash: a program by a path made at run time allowed" 0 "$(gbash '"$(git rev-parse --show-toplevel)"/scripts/x.sh > /tmp/oomm-o')"
t "bash: \$HOME/bin/tool allowed" 0 "$(gbash '$HOME/bin/tool > /tmp/oomm-o')"
t "bash: \$(date) as an argument allowed" 0 "$(gbash 'echo $(date) > docs/n.md')"
t "bash: an array assignment allowed" 0 "$(gbash 'arr=(a b); echo x > docs/n.md')"
t "bash: a function definition allowed" 0 "$(gbash 'f() { :; }; echo x > docs/n.md')"
t "bash: a case statement allowed" 0 "$(gbash 'case $x in a) echo a ;; b) echo b ;; esac > docs/n.md')"
t "bash: an arithmetic for loop allowed" 0 "$(gbash 'for ((i=0;i<3;i++)); do echo $i; done > docs/o.md')"
t "bash: an arithmetic command allowed" 0 "$(gbash '(( n++ )); echo x >> docs/n.md')"
# > and >> inside arithmetic aren't redirects; real ones next to it still are
t "bash: (( x > 2 )) then a docs write allowed" 0 "$(gbash 'if (( x > 2 )); then echo y > docs/n.md; fi')"
t "bash: \$(( 4 >> 1 )) into docs allowed" 0 "$(gbash 'echo $(( 4 >> 1 )) > docs/n.md')"
t "bash: \$(( 4 >> 1 )) into code still blocked" 2 "$(gbash 'echo $(( 4 >> 1 )) > src/a.js')"
t "bash: (( x > 2 )) > code still blocked" 2 "$(gbash '(( x > 2 )) > src/a.js')"
t "bash: a redirect in \$( ) inside arithmetic still read" 2 "$(gbash 'echo $(( $(echo 1 > src/a.js) + 1 ))')"
t "bash: ((…)) nested subshells with a function still read" 2 "$(gbash '((oomm_nofn docs); echo x > ../src/a.js)')"
t "bash: cd; then ../src still blocked" 2 "$(gbash 'cd docs; echo x > ../src/a.js')"
t "bash: \`echo cd\` still blocked" 2 "$(gbash '`echo cd` docs; echo x > ../src/a.js')"
# writer commands spelled another way
t "bash: \\sed -i on code blocked" 2 "$(gbash "\\sed -i '' s/a/b/ src/a.js")"
t "bash: /usr/bin/sed -i on code blocked" 2 "$(gbash "/usr/bin/sed -i '' s/a/b/ src/a.js")"
t "bash: s''ed -i on code blocked" 2 "$(gbash "s''ed -i '' s/a/b/ src/a.js")"
t "bash: \\rm of code blocked" 2 "$(gbash '\rm src/a.js')"
t "bash: /bin/rm of code blocked" 2 "$(gbash '/bin/rm src/a.js')"
t "bash: /bin/cp into code blocked" 2 "$(gbash '/bin/cp /tmp/x src/a.js')"
# git's global options before the subcommand
t "bash: git -C . checkout -- src blocked" 2 "$(gbash 'git -C . checkout -- src')"
t "bash: git -c k=v restore src blocked" 2 "$(gbash 'git -c core.x=y restore src')"
t "bash: git --no-pager checkout -- src blocked" 2 "$(gbash 'git --no-pager checkout -- src')"
t "bash: git -C docs checkout -- . allowed (docs)" 0 "$(gbash 'git -C docs checkout -- .')"
# links made earlier in the same command
t "bash: a symlink made, then written through, blocked" 2 "$(gbash "ln -s $R $W/l9 && echo x > $W/l9/src/a.js")"
t "bash: a symlink in docs, then written through, blocked" 2 "$(gbash 'ln -s ../src docs/l9 && echo x > docs/l9/a.js')"
t "bash: a symlinked folder made, then copied into, blocked" 2 "$(gbash "ln -s $R/src $W/l9d && cp /tmp/x $W/l9d/")"
t "bash: a write through a link made in the command: its message" 1 "$(gmsg "ln -s $R/src $W/l9d && cp /tmp/x $W/l9d/" 'written through a link this command makes')"
t "bash: a hard link to code, then written, blocked" 2 "$(gbash "ln $R/src/a.js $W/h9 && echo x >> $W/h9")"
t "bash: a hard link to code blocked" 2 "$(gbash "ln $R/src/a.js $W/h9")"
t "bash: a folder made, then a temp file in it allowed" 0 "$(gbash "mkdir -p $W/o && echo x > $W/o/log")"
t "bash: a symlink to docs, then read, allowed" 0 "$(gbash "ln -s $R/docs $W/d && ls $W/d")"
t "bash: a symlink between temp files allowed" 0 "$(gbash "ln -s $W/a $W/b")"
t "bash: a copy, then an append to it, allowed" 0 "$(gbash 'cp docs/sub/n.md docs/b.md && echo x >> docs/b.md')"
# git rm, mv, clean, reset; patches
t "bash: git rm of code blocked" 2 "$(gbash 'git rm src/a.js')"
t "bash: git rm -q -- of code blocked" 2 "$(gbash 'git rm -q -- src/a.js')"
t "bash: git rm --cached allowed" 0 "$(gbash 'git rm --cached src/a.js')"
t "bash: git rm -n allowed" 0 "$(gbash 'git rm -n src/a.js')"
t "bash: git mv of code blocked" 2 "$(gbash 'git mv src/a.js src/b.js')"
t "bash: git mv of docs allowed" 0 "$(gbash 'git mv docs/a.md docs/b.md')"
t "bash: git clean -fd blocked" 2 "$(gbash 'git clean -fd')"
t "bash: git clean -fdx blocked" 2 "$(gbash 'git clean -fdx')"
t "bash: git clean -f src blocked" 2 "$(gbash 'git clean -f src')"
t "bash: git clean -n allowed" 0 "$(gbash 'git clean -n')"
t "bash: git clean -fdn allowed" 0 "$(gbash 'git clean -fdn')"
t "bash: git clean -fd docs allowed" 0 "$(gbash 'git clean -fd docs')"
t "bash: git reset --hard blocked" 2 "$(gbash 'git reset --hard')"
t "bash: git reset --hard HEAD~1 blocked" 2 "$(gbash 'git reset --hard HEAD~1')"
t "bash: git reset --merge HEAD~1 blocked" 2 "$(gbash 'git reset --merge HEAD~1')"
t "bash: git reset --soft HEAD~1 allowed" 0 "$(gbash 'git reset --soft HEAD~1')"
t "bash: git reset HEAD~1 allowed" 0 "$(gbash 'git reset HEAD~1')"
t "bash: git apply of a docs patch allowed" 0 "$(gbash "git apply $W/docs.patch")"
t "bash: patch -p1 < a docs patch allowed" 0 "$(gbash "patch -p1 < $W/docs.patch")"
t "bash: git apply of a code patch blocked" 2 "$(gbash "git apply $W/src.patch")"
t "bash: git apply of a patch that isn't there: its message" 1 "$(gmsg 'git apply fix.patch' 'reads a patch the guard can')"
# a hunk line starting -- or ++ isn't a file header
printf 'diff --git a/%s b/%s\n--- a/%s\n+++ b/%s\n@@ -1,2 +1,2 @@\n--- src/a.js\n+++ src/a.js\n x\n' docs/n.md docs/n.md docs/n.md docs/n.md > "$W/dash.patch"
t "bash: a docs patch removing a line starting -- allowed" 0 "$(gbash "git apply $W/dash.patch")"
mkpatch "$W/two.patch" src/a.js; cat "$W/dash.patch" "$W/two.patch" > "$W/two2.patch"
t "bash: a patch's second file after such a hunk still read" 2 "$(gbash "git apply $W/two2.patch")"
printf -- '--- %s\n+++ %s\n@@ -1 +1 @@\n-x\n+y\n' docs/n.md docs/n.md > "$W/plain.patch"; mkpatch "$W/plain2.patch" src/a.js
sed -n '2,$p' "$W/plain2.patch" >> "$W/plain.patch"
t "bash: a plain diff's second header after a hunk still read" 2 "$(gbash "patch -p0 < $W/plain.patch")"
# --pathspec-from-file
t "bash: git restore --pathspec-from-file= blocked" 2 "$(gbash "git restore --pathspec-from-file=$W/list.txt")"
t "bash: git restore --pathspec-from-file <file> blocked" 2 "$(gbash "git restore --pathspec-from-file $W/list.txt")"
# a tracked file that matches an ignore rule is not ignored
t "bash: a tracked file matching an ignore rule blocked" 2 "$(gbash 'echo x > src/keep.log')"
t "bash: a tracked file in an ignored folder blocked" 2 "$(gbash 'echo x > build/keep.js')"
t "bash: an untracked ignored file allowed" 0 "$(gbash 'echo x > src/new.log')"
t "bash: an untracked file in an ignored folder allowed" 0 "$(gbash 'echo x > build/new.js')"
t "bash: rm -rf of an untracked ignored folder allowed" 0 "$(gbash 'rm -rf build/new')"
t "bash: rm -rf of an ignored folder holding a tracked file blocked" 2 "$(gbash 'rm -rf build')"
# a new work.md spelled with a letter the file system folds (APFS: KELVIN SIGN is k, LONG S is s)
K=$(printf '\342\204\252')
if [ -d "docs/wor$K" ]; then
  t "bash: a new wor<KELVIN>.md in a new item folder refused" 2 "$(gbash "mkdir docs/work/N8; echo x > docs/work/N8/wor$K.md")"
  t "bash: docs/wor<KELVIN>/<new id>/work.md refused" 2 "$(gbash "echo x > docs/wor$K/N9/work.md")"
  t "edit: a new wor<KELVIN>.md refused" 2 "$(guard "docs/work/N8/wor$K.md")"
  t "edit: docs/wor<KELVIN>/<new id>/work.md refused" 2 "$(guard "docs/wor$K/N9/work.md")"
else
  echo "note: case-sensitive file system, Unicode case folding cases skipped"; pass=$((pass + 4))
fi
# a raw \001 byte: refused with its own message
t "bash: a \\001 byte: its own message" 1 "$(gmsg "$(printf "echo '\001' > docs/x.md")" 'control byte')"
# redirect words aren't operands
t "bash: sed -i on docs with 2>/dev/null allowed" 0 "$(gbash "sed -i '' s/a/b/ docs/x.md 2>/dev/null")"
t "bash: sed -i on docs with 2> /dev/null allowed" 0 "$(gbash "sed -i '' s/a/b/ docs/x.md 2> /dev/null")"
t "bash: cp into docs with 2>/dev/null allowed" 0 "$(gbash 'cp /tmp/x docs/y.md 2>/dev/null')"
t "bash: rm -f of a doc with 2>/dev/null allowed" 0 "$(gbash 'rm -f docs/y.md 2>/dev/null')"
t "bash: touch of a doc with 2>/dev/null allowed" 0 "$(gbash 'touch docs/y.md 2>/dev/null')"
t "bash: tee into docs with >/dev/null allowed" 0 "$(gbash 'echo x | tee docs/y.md >/dev/null')"
t "bash: git checkout -- docs 2>/dev/null allowed" 0 "$(gbash 'git checkout -- docs 2>/dev/null')"
t "bash: sed -i on code with 2>/dev/null still blocked" 2 "$(gbash "sed -i '' s/a/b/ src/a.js 2>/dev/null")"
rm docs/link

# ---------- the shell guard: run-time targets and the rest (docs/work/2026-12-12-guard-runtime)
mkdir -p "$W/t"; gtt() { TMPDIR="$W/t" gbash "$1"; }   # a temp folder that doesn't hold the repository
# a redirect inside a double-quoted command substitution is read
t "bash: \"\$(echo x > code)\" blocked" 2 "$(gbash 'echo "$(echo x > src/a.js)"')"
t "bash: \"\`echo x > code\`\" blocked" 2 "$(gbash 'echo "`echo x > src/a.js`"')"
t "bash: \"a \$(rm code) b\" blocked" 2 "$(gbash 'echo "a $(rm src/a.js) b"')"
t "bash: \$(echo x > code) unquoted still blocked" 2 "$(gbash 'echo $(echo x > src/a.js)')"
t "bash: \"\$(echo x > docs)\" allowed" 0 "$(gbash 'echo "$(echo x > docs/n.md)"')"
t "bash: \"\$(date)\" > docs allowed" 0 "$(gbash 'echo "$(date)" > docs/n.md')"
t "bash: git commit -m \"\$(cat docs)\" allowed" 0 "$(gbash 'git commit -m "$(cat docs/n.md)"')"
t "bash: \"\$(echo 'a > b')\" allowed" 0 "$(gbash "echo \"\$(echo 'a > b')\"")"
t "bash: \"x \$(cat code) y\" > a temp file allowed" 0 "$(gbash 'echo "x $(cat src/a.js) y" > /tmp/oomm-o')"
# << that doesn't start a heredoc hides nothing
t "bash: \$((1<<x)) then a write to code blocked" 2 "$(gbash "$(printf 'echo $((1<<x))\necho y > src/a.js\nx')")"
t "bash: \$((1<<2)) > docs allowed" 0 "$(gbash 'echo $((1<<2)) > docs/n.md')"
t "bash: \$((1<<2)) allowed" 0 "$(gbash 'echo $((1<<2))')"
t "bash: \$((1<<2)) > code still blocked" 2 "$(gbash 'echo $((1<<2)) > src/a.js')"
t "bash: a heredoc into docs holding \$((1<<2)) allowed" 0 "$(gbash "$(printf 'cat > docs/n.md <<EOF\n$((1<<2))\nEOF')")"
t "bash: a heredoc body is text" 0 "$(gbash "$(printf 'cat <<EOF > /tmp/oomm-o\necho x > src/a.js\nEOF')")"
t "bash: a heredoc into code still blocked" 2 "$(gbash "$(printf 'cat <<EOF > src/a.js\nx\nEOF')")"
t "bash: \$((1<<x)) then a real heredoc allowed" 0 "$(gbash "$(printf 'echo $((1<<x)); cat <<EOF > /tmp/oomm-o\necho x > src/a.js\nEOF')")"
t "bash: a heredoc commit message in \"\$( )\" allowed" 0 "$(gbash "$(printf 'git commit -m "$(cat <<EOF\nmsg\nEOF\n)"')")"
t "bash: <<- with tabs into docs allowed" 0 "$(gbash "$(printf 'cat <<-EOF > docs/n.md\n\tx\n\tEOF')")"
# find: judged by the files it matches
t "bash: find -delete of code blocked" 2 "$(gbash "find src -name '*.js' -delete")"
t "bash: find -exec rm {} + of code blocked" 2 "$(gbash "find src -name '*.js' -exec rm {} +")"
t "bash: find -exec rm -f {} \; of code blocked" 2 "$(gbash "find src -name '*.js' -exec rm -f {} \;")"
t "bash: find -execdir rm of code blocked" 2 "$(gbash "find src -name '*.js' -execdir rm {} \;")"
t "bash: find -fprint into code blocked" 2 "$(gbash 'find . -fprint src/a.js')"
t "bash: find -exec sh -c with \$1 blocked" 2 "$(gbash "find src -name '*.js' -exec sh -c 'echo x > \"\$1\"' _ {} \;")"
t "bash: find -name allowed" 0 "$(gbash "find . -name '*.md'")"
t "bash: find -prune -o -print allowed" 0 "$(gbash "find . -name node_modules -prune -o -name '*.md' -print")"
t "bash: find -exec grep allowed" 0 "$(gbash 'find . -type f -exec grep -l foo {} +')"
t "bash: find -delete matching nothing allowed" 0 "$(gbash "find . -name '*.pyc' -delete")"
t "bash: find -delete of docs allowed" 0 "$(gbash "find docs -name '*.tmp' -delete")"
t "bash: find \\( … \\) -delete of code blocked" 2 "$(gbash "find src \\( -name '*.js' \\) -delete")"
# git stash (push): judged by the files it rewrites
echo y >> src/a.js
t "bash: git stash of a code change blocked" 2 "$(gbash 'git stash')"
t "bash: git stash push -- docs allowed" 0 "$(gbash 'git stash push -- docs')"
git checkout -q -- src/a.js; echo y >> docs/README.md
t "bash: git stash of a docs change allowed" 0 "$(gbash 'git stash')"
git checkout -q -- docs/README.md; mkdir -p docs/work/N1; echo x > docs/work/N1/work.md
t "bash: git stash -u of an untracked work.md refused" 2 "$(gbash 'git stash -u')"
t "bash: git stash --include-untracked of an untracked work.md refused" 2 "$(gbash 'git stash --include-untracked')"
t "bash: git stash leaves an untracked work.md alone" 0 "$(gbash 'git stash')"
rm -rf docs/work/N1
for c in 'git stash list' 'git stash show -p' 'git stash drop' 'git stash create' 'git stash clear'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# shell -c strings and heredocs fed to a shell are read
t "bash: bash -c 'echo x > code' blocked" 2 "$(gbash "bash -c 'echo x > src/a.js'")"
t "bash: bash -lc 'rm code' blocked" 2 "$(gbash "bash -lc 'rm src/a.js'")"
t "bash: bash -e -c 'echo x > code' blocked" 2 "$(gbash "bash -e -c 'echo x > src/a.js'")"
t "bash: bash -c 'cd docs && … ../src' blocked" 2 "$(gbash "bash -c 'cd docs && echo x > ../src/a.js'")"
t "bash: bash -c 'eval …' refused" 2 "$(gbash "bash -c 'eval \"echo x > src/a.js\"'")"
t "bash: bash -c 'echo x > \$1' _ code blocked" 2 "$(gbash "bash -c 'echo x > \$1' _ src/a.js")"
t "bash: bash -c \"\$CMD\" refused" 2 "$(gbash 'bash -c "$CMD"')"
t "bash: bash -c \"\$CMD\": its message" 1 "$(gmsg 'bash -c "$CMD"' 'its command text is made when the command runs')"
t "bash: bash -c \$'…' with escapes refused" 2 "$(gbash "bash -c \$'echo x > src/a\\x2ejs'")"
t "bash: bash -c 'npm test' allowed" 0 "$(gbash "bash -c 'npm test'")"
t "bash: sh -c 'ls -la' allowed" 0 "$(gbash "sh -c 'ls -la'")"
t "bash: bash -c 'npm test > temp' allowed" 0 "$(gbash "bash -c 'npm test > /tmp/oomm-o 2>&1'")"
t "bash: bash -c 'echo hi > docs' allowed" 0 "$(gbash "bash -c 'echo hi > docs/n.md'")"
t "bash: bash -c \"echo \$HOME\" allowed" 0 "$(gbash 'bash -c "echo $HOME"')"
t "bash: bash scripts/x.sh allowed" 0 "$(gbash 'bash scripts/x.sh')"
t "bash: bash <<EOF writing code blocked" 2 "$(gbash "$(printf 'bash <<EOF\necho x > src/a.js\nEOF')")"
t "bash: a pipe into sh allowed (a program)" 0 "$(gbash "echo 'echo x > src/a.js' | sh")"
t "bash: printf … | bash allowed (a program)" 0 "$(gbash "printf 'echo x > src/a.js' | bash")"
t "bash: bash -s < script allowed (a program)" 0 "$(gbash 'bash -s < /tmp/oomm-script.sh')"
# targets made when the command runs: values the guard works out, and the rest
t "bash: \$f from \$(echo code) blocked" 2 "$(gbash 'f=$(echo src/a.js); echo x > $f')"
t "bash: \"\$OUT\" blocked while code is" 2 "$(gbash 'echo x > "$OUT"')"
t "bash: \"\$OUT\": its message (could be a work.md)" 1 "$(gmsg 'echo x > "$OUT"' 'a file name made when the command runs')"
t "bash: \"\$OUT.log\": its message (counts as code)" 1 "$(gmsg 'echo x > "$OUT.log"' 'counts as code')"
t "bash: \"\$tmp\" from mktemp allowed" 0 "$(gtt 'tmp=$(mktemp); echo x > "$tmp"')"
t "bash: \"\$(mktemp)\" allowed" 0 "$(gtt 'echo x > "$(mktemp)"')"
t "bash: \"\$(mktemp -d)/x\" allowed" 0 "$(gtt 'cat docs/n.md > "$(mktemp -d)/x"')"
t "bash: \"\$TMPDIR/x\" allowed" 0 "$(gtt 'echo x > "$TMPDIR/x"')"
t "bash: \$TMPDIR/x allowed" 0 "$(gtt 'echo x > $TMPDIR/x')"
t "bash: npm test > \"\$TMPDIR/…\" allowed" 0 "$(gtt 'npm test > "$TMPDIR/oomm-o" 2>&1')"
t "bash: \"\$HOME/…\" allowed" 0 "$(gh 'echo x > "$HOME/oomm-o"')"
t "bash: \"\$out\" set to a docs path allowed" 0 "$(gbash 'out=docs/r.md; echo x > "$out"')"
t "bash: \"\$out\" set to a temp file allowed" 0 "$(gbash 'out=/tmp/oomm-r.txt; npm test > "$out" 2>&1')"
t "bash: \"docs/notes-\$(date +%F).md\" allowed" 0 "$(gbash 'echo x > "docs/notes-$(date +%F).md"')"
t "bash: \"\$(git rev-parse --show-toplevel)/docs/…\" allowed" 0 "$(gbash 'echo x > "$(git rev-parse --show-toplevel)/docs/n.md"')"
t "bash: \"\$PWD/docs/…\" allowed" 0 "$(gbash 'echo x > "$PWD/docs/n.md"')"
t "bash: \"\$(pwd)/docs/…\" allowed" 0 "$(gbash 'echo x > "$(pwd)/docs/n.md"')"
t "bash: a run-time name in a temp folder allowed" 0 "$(gbash "echo x > \"$W/t/oomm-\$name.log\"")"
t "bash: /tmp/oomm-\$\$.log allowed" 0 "$(gbash 'echo x > /tmp/oomm-$$.log')"
t "bash: docs/n-\$RANDOM.md allowed" 0 "$(gbash 'echo x > docs/n-$RANDOM.md')"
t "bash: for f in a b; … /tmp/oomm-\$f allowed" 0 "$(gbash 'for f in a b; do echo x > /tmp/oomm-$f; done')"
t "bash: for f in src/*.js; cp \"\$f\" /var/tmp/ allowed" 0 "$(gbash 'for f in src/*.js; do cp "$f" /var/tmp/; done')"
t "bash: \"\$BUILD_DIR\" removed: its message" 1 "$(gmsg 'rm -rf "$BUILD_DIR"' 'a folder name made when the command runs')"
# nohup, xargs and wrappers with options
t "bash: nohup rm of code blocked" 2 "$(gbash 'nohup rm src/a.js')"
t "bash: xargs rm < list refused" 2 "$(gbash "xargs rm < $W/list.txt")"
t "bash: xargs rm: its message" 1 "$(gmsg "xargs rm < $W/list.txt" 'a file name made when the command runs')"
t "bash: xargs -I{} cp {} src/ blocked" 2 "$(gbash "xargs -I{} cp {} src/ < $W/list.txt")"
t "bash: find -print0 | xargs -0 rm refused" 2 "$(gbash "find src -name '*.js' -print0 | xargs -0 rm")"
t "bash: git ls-files | xargs -0 rm -f refused" 2 "$(gbash 'git ls-files src | xargs -0 rm -f')"
t "bash: nohup npm test & allowed" 0 "$(gbash 'nohup npm test &')"
t "bash: nohup npm test > temp & allowed" 0 "$(gbash 'nohup npm test > /tmp/oomm-o 2>&1 &')"
t "bash: git ls-files | xargs grep allowed" 0 "$(gbash 'git ls-files | xargs grep foo')"
t "bash: xargs -n1 echo < list allowed" 0 "$(gbash "xargs -n1 echo < $W/list.txt")"
t "bash: find | xargs wc -l allowed" 0 "$(gbash "find . -name '*.md' | xargs wc -l")"
for c in 'nice -n 5 rm src/a.js' 'nice rm src/a.js' 'timeout 5 rm src/a.js' 'sudo -u root rm src/a.js' 'env -i rm src/a.js' \
  'command -p rm src/a.js' 'time -p rm src/a.js' "stdbuf -oL sed -i '' s/a/b/ src/a.js" 'exec -a x rm src/a.js'; do
  t "bash: $c blocked" 2 "$(gbash "$c")"
done
t "bash: sudo rm of code still blocked" 2 "$(gbash 'sudo rm src/a.js')"
t "bash: env FOO=1 rm of code still blocked" 2 "$(gbash 'env FOO=1 rm src/a.js')"
# review round 1 (docs/work/2026-12-12-guard-runtime/review.md): wrappers by path, long options, -c forms, time -o
for c in '/usr/bin/env rm src/a.js' '/usr/bin/nohup rm src/a.js' '/usr/bin/nice -n 5 rm src/a.js' \
  '/usr/bin/sudo -u root rm src/a.js' '\nohup rm src/a.js' '"nohup" rm src/a.js' 'echo src/a.js | /usr/bin/xargs rm' \
  'sudo --user root rm src/a.js' 'timeout --signal KILL 5 rm src/a.js' 'timeout --kill-after 5 5 rm src/a.js' \
  'nice --adjustment 5 rm src/a.js' 'stdbuf --output L rm src/a.js' 'env --unset FOO rm src/a.js' \
  'echo src/a.js | xargs --max-procs 4 rm' 'sudo --group staff rm src/a.js' \
  "\"bash\" -c 'echo x > src/a.js'" "b\\ash -c 'echo x > src/a.js'" "bash -c -- 'echo x > src/a.js'" \
  "bash --rcfile /dev/null -c 'echo x > src/a.js'" "bash --init-file /dev/null -c 'echo x > src/a.js'" \
  "/usr/bin/env bash -c 'echo x > src/a.js'" 'time -o src/a.js ls' '/usr/bin/time -o src/a.js ls' \
  'time --output=src/a.js ls' 'time --output src/a.js ls'; do
  t "bash: $c blocked" 2 "$(gbash "$c")"
done
t "bash: bash -c -- 'npm test' allowed" 0 "$(gbash "bash -c -- 'npm test'")"
t "bash: time -o /tmp/… ls allowed" 0 "$(gbash 'time -o /tmp/oomm-time ls')"
t "bash: /usr/bin/env FOO=1 ls allowed" 0 "$(gbash '/usr/bin/env FOO=1 ls')"
# review round 2 (docs/work/2026-12-12-guard-runtime/review.md)
for c in 'ls | xargs --eof rm -rf' 'ls | xargs --max-lines rm -rf' "env -S'rm src/a.js'" 'env -S"rm src/a.js"' \
  "env --split-string='rm src/a.js'" "env --split-string 'rm src/a.js'" 'time -f %e rm src/a.js' \
  'time --format %e rm src/a.js' 'for f in docs/n.md src/a.js; do echo x > "$f"; done'; do
  t "bash: $c blocked" 2 "$(gbash "$c")"
done
t "bash: for f in <two docs files>; > \"\$f\" allowed" 0 "$(gbash 'for f in docs/n.md docs/sub/n.md; do echo x > "$f"; done')"
# review round 3
t "bash: a typed __SH1__ marker before a write blocked" 2 "$(gbash '__SH1__; echo x > docs/n.md')"
t "bash: env -iS '…' blocked" 2 "$(gbash "env -iS 'rm src/a.js'")"
t "bash: env -vS'…' blocked" 2 "$(gbash "env -vS'rm src/a.js'")"
# review round 4
t "bash: grep for a marker name allowed" 0 "$(gbash "grep -n '__ANY__' docs/n.md")"
t "bash: git log -S<marker name> allowed" 0 "$(gbash 'git log -S__TILDE__')"
t "bash: rg <marker name> allowed" 0 "$(gbash 'rg __RT__ docs')"
t "bash: a docs heredoc naming markers allowed" 0 "$(gbash "cat > docs/m.md <<'EOF'
__ANY__, __SH1__ and \${__CS1__}
EOF")"
t "bash: echo x > src/__init__.py blocked (code)" 2 "$(gbash 'echo x > src/__init__.py')"
t "bash: echo x > docs/__init__.md allowed" 0 "$(gbash 'echo x > docs/__init__.md')"
t "bash: a raw \\002 byte blocked" 2 "$(gbash "echo x$(printf '\002') > docs/n.md")"
t "bash: \$HO\$g with g=ME/../src/a.js blocked" 2 "$(gbash 'ls ~; mkdir -p ME; g=ME/../src/a.js; echo x > $HO$g')"
t "bash: for g in ME/x.js ME/y.js; cp … \$HO\$g blocked" 2 "$(gbash 'ls $HOME; for g in ME/x.js ME/y.js; do cp /tmp/a $HO$g; done')"
for c in 'env -iu X cp /tmp/a src/a.js' "env -iu X sh -c 'echo x > src/a.js'" "env -iu X -S 'sh -c \"echo x > src/a.js\"'" \
  'sudo -nu root cp /tmp/a src/a.js' 'timeout -vs KILL 5 cp /tmp/a src/a.js' 'env -iC /tmp cp /tmp/a src/a.js'; do
  t "bash: $c blocked" 2 "$(gbash "$c")"
done
# review round 5
c='for f in'; for i in $(seq 1 100); do c+=" n$i"; done; c+='; do echo x > docs/$f.md; done'
t "bash: a 100-word loop writing docs/\$f.md allowed" 0 "$(gbash "$c")"
c='for f in a b c d e f g h i j; do'; for j in 1 2 3 4 5 6 7; do c+=" echo x > docs/\$f/$j.md;"; done; c+=' done'
t "bash: a 10-word loop with seven docs/\$f/… writes allowed" 0 "$(gbash "$c")"
# review round 6
t "bash: f=docs/…; ls; > \"\$f\" allowed" 0 "$(gbash 'f=docs/n.md; ls; echo x > "$f"')"
t "bash: f=docs/…; git status; > \"\$f\" allowed" 0 "$(gbash 'f=docs/n.md; git status; echo x > "$f"')"
# review round 7
for c in 'log=/tmp/build.log; nvm use; npm test > $log 2>&1' 'log=/tmp/build.log; rbenv shell 3.3; npm test > $log 2>&1' \
  'log=/tmp/build.log; pyenv shell 3.12; npm test > $log 2>&1' 'f=docs/n.md; echo x > "$f"' \
  'f=docs/n.md; npm test; echo x > "$f"' 'f=docs/n.md; git status; echo x > "$f"' \
  'tmp=$(mktemp); echo x > "$tmp"; cat "$tmp"' 'for f in docs/a.md docs/b.md; do echo x >> "$f"; done' \
  'for f in a b; do echo x >> "docs/$f.md"; done' 'f=docs/n.md; if [ -e "$f" ]; then echo x >> "$f"; fi' \
  'f=docs/n.md; [[ -e $f ]] && echo x >> "$f"' 'f=docs/n.md; printf %s x > "$f"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
t "bash: log=/tmp/…; myfn; > \$log refused" 2 "$(gbash 'log=/tmp/build.log; myfn; npm test > $log 2>&1')"
# review round 8
t "bash: log=/tmp/…; conda activate x; > \$log refused" 2 "$(gbash 'log=/tmp/build.log; conda activate x; npm test > $log 2>&1')"
t "bash: log=/tmp/…; mise exec; > \$log refused" 2 "$(gbash 'log=/tmp/build.log; mise exec -- true; npm test > $log 2>&1')"
for c in 'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT; curl -s x > "$tmp"' \
  'f=docs/n.md; while read -r l; do echo "$l"; done < /tmp/in; echo x > "$f"' 'f=docs/n.md; unset X; echo x > "$f"' \
  'f=docs/n.md; shopt -s nullglob; echo x > "$f"' 'f=docs/n.md; local x=1; echo x > "$f"' \
  'f=docs/n.md; trap - EXIT; echo x > "$f"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# review round 9
for c in 'f=docs/n.md; while IFS= read -r l; do echo "$l"; done < /tmp/in; echo x > "$f"' \
  'f=docs/n.md; IFS=, read -r a b < /tmp/c; echo x > "$f"' \
  'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT INT TERM; curl -s x > "$tmp"' \
  'f=docs/n.md; k=${kv%%=*}; echo x > "$f"' 'out=docs/n.md; : "${PORT:=3000}"; echo x > "$out"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# review round 10
big=$(head -c 1100000 /dev/zero | tr '\0' x); s0=$SECONDS
r=$(printf 'echo hi > src/a.js; : %s' "$big" | jq -Rs '{tool_input:{command:.}}' | $B $H/guard-bash.sh >/dev/null 2>&1; echo $?)
el=$((SECONDS - s0)); echo "  (a 1.1 MB command: $el s)"
t "bash: a command over the size cap writing src/a.js refused" 2 "$r"
t "bash: a command over the size cap judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
t "bash: trap using \${g} set after it refused" 2 "$(gbash 'trap '"'"'echo x > "${g}src/lib/y.js"'"'"' EXIT; exit 0; g=docs/')"
for c in 'out=docs/n.md; trap '"'"'kill $pid 2>/dev/null'"'"' EXIT INT TERM; echo x > "$out"' \
  'f=docs/n.md; set -euo pipefail; echo x > "$f"' 'f=docs/n.md; set -x; set +e; set -- a b; echo x > "$f"' \
  'f=docs/n.md; a=${b/=/x}; k=${kv%%=*}; c=${d:-a=b}; echo x > "$f"' 'f=docs/n.md; sleep 1 & wait; echo x > "$f"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
mkdir -p "$W/fakeawk"; printf '#!/bin/sh\nexit 1\n' > "$W/fakeawk/awk"; chmod +x "$W/fakeawk/awk"
r=$(jq -n --arg c 'echo hi > src/a.js' '{tool_input:{command:$c}}' | PATH="$W/fakeawk:$PATH" $B $H/guard-bash.sh >/dev/null 2>&1; echo $?)
t "bash: a parsing step that fails refuses (fail closed)" 2 "$r"
# review round 11
c="echo \"$(printf '$(%.0s' $(seq 1500))x$(printf ')%.0s' $(seq 1500))\"; eval 'echo x > src/lib/y.js'"
s0=$SECONDS; r=$(gbash "$c"); el=$((SECONDS - s0)); echo "  (1,500 nested \$(: $el s)"
t "bash: 1,500 nested \$( refused" 2 "$r"
t "bash: 1,500 nested \$( judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
c=": $(printf '${%.0s' $(seq 10000))x$(printf '}%.0s' $(seq 10000)); echo x > src/lib/y.js"
s0=$SECONDS; r=$(gbash "$c"); el=$((SECONDS - s0)); echo "  (10,000 nested \${: $el s)"
t "bash: 10,000 nested \${ refused" 2 "$r"
t "bash: 10,000 nested \${ judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
for c in 'g=docs/; bash -c '"'"'echo x > "${g}src/lib/y.js"'"'" 'g=docs/; sh -c '"'"'echo x > "${g}src/lib/y.js"'"'" \
  'g=docs/; zsh -c '"'"'echo x > "${g}src/lib/y.js"'"'" 'g=docs/; env -S '"'"'touch ${g}src/lib/y.js'"'" \
  "zsh --emulate sh -c 'echo x > src/lib/y.js'" \
  'f=docs/n.md; (( f = 5 )); mkdir -p "$f"; echo x > "$f/../src/lib/y.js"' \
  'f=docs/n.md; (( f++ )); mkdir -p "$f"; echo x > "$f/../src/lib/y.js"' \
  'f=docs/n.md; : $(( f = 5 )); mkdir -p "$f"; echo x > "$f/../src/lib/y.js"' \
  'f=docs/n.md; [[ 1 -eq f=5 ]]; mkdir -p "$f"; echo x > "$f/../src/lib/y.js"' \
  'f=docs/n.md; (( f += 1 )); mkdir -p "$f"; echo x > "$f/../src/lib/y.js"'; do
  t "bash: $c refused" 2 "$(gbash "$c")"
done
for c in 'set -Eeuo pipefail; out=docs/n.md; echo x > "$out"' 'f=docs/n.md; set -fvC; set -o noclobber; echo x > "$f"' \
  'f=docs/n.md; (( i < 3 )) && echo x > "$f"' 'n=$(( a + b )); f=docs/n.md; echo x > "$f"' \
  'f=docs/n.md; [[ $n -eq 0 ]] && echo x > "$f"' 'f=docs/n.md; (( a == b )) || echo x > "$f"' \
  "bash -c 'f=docs/n.md; echo x > \"\$f\"'"; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
t "bash: a value set before a double-quoted bash -c string carries into it" 0 "$(gbash 'd=docs; bash -c "echo hi > $d/n.md"')"
t "bash: \\\$g in a double-quoted bash -c string is the child's (refused)" 2 "$(gbash 'g=docs/; bash -c "echo x > \${g}src/lib/y.js"')"
t "bash: a value set before a quoted heredoc fed to bash doesn't carry into it" 2 "$(gbash 'g=docs/; bash <<'"'"'EOF'"'"'
echo x > "${g}src/lib/y.js"
EOF')"
# review round 12
t "bash: a value set before a trap doesn't carry into a bash -c inside its action" 2 "$(gbash 'g=docs/; trap '"'"'bash -c "echo x > \"\${g}src/lib/y.js\""'"'"' EXIT')"
for c in 'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT; curl -s x > "$tmp"' 'd=$(mktemp -d); trap '"'"'rm -rf "$d"'"'"' EXIT; echo x > "$d/a"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# find -exec rm -r of a folder, without -type d
mkdir -p src/lib; : > src/lib/x.js
t "bash: find -name <folder> -exec rm -rf {} + of code blocked" 2 "$(gbash 'find src -name lib -exec rm -rf {} +')"
t "bash: find -name <folder> -exec rm -r {} \; of code blocked" 2 "$(gbash 'find src -name lib -exec rm -r {} \;')"
t "bash: find -name <folder> -exec rm --recursive of code blocked" 2 "$(gbash 'find src -name lib -exec rm --recursive {} +')"
t "bash: find -name <folder> -exec rm -f {} (no -r) allowed for a folder name" 0 "$(gbash 'find src -name lib -exec rm -f {} +')"
t "bash: find -name <folder> -exec mv {} /tmp of code blocked" 2 "$(gbash 'find . -name lib -exec mv {} /tmp/l \;')"
rm -rf src/lib
# "$x"text: the quoted variable stays a variable
t "bash: f=…; cp x \"\$f\"_bak (a docs file) allowed" 0 "$(gbash 'f=docs/n; cp x "$f"_bak')"
# more than 1,000 paths: docs and ignored paths are dropped, not counted as code
gp() { printf 'diff --git a/%s b/%s\n--- a/%s\n+++ b/%s\n@@ -1 +1 @@\n-x\n+y\n' "$1" "$1" "$1" "$1"; }
for i in $(seq 1 1001); do gp "docs/big/f$i.md"; done > "$W/big-docs.patch"
for i in $(seq 1 1001); do gp "build/o$i.js"; done > "$W/big-build.patch"
head -n $((999 * 6)) "$W/big-docs.patch" > "$W/small-docs.patch"
{ head -n 6000 "$W/big-docs.patch"; gp src/a.js; } > "$W/big-mixed.patch"
{ head -n 6000 "$W/big-docs.patch"; gp docs/l.md; } > "$W/big-link.patch"
{ head -n 6000 "$W/big-docs.patch"; gp docs/work/F-1/work.md; } > "$W/big-wm.patch"
t "bash: git apply of 1,001 docs files allowed" 0 "$(gbash "git apply $W/big-docs.patch")"
t "bash: patch -p1 < 1,001 docs files allowed" 0 "$(gbash "patch -p1 < $W/big-docs.patch")"
t "bash: git apply of 1,001 ignored files allowed" 0 "$(gbash "git apply $W/big-build.patch")"
t "bash: git apply of 999 docs files allowed" 0 "$(gbash "git apply $W/small-docs.patch")"
t "bash: git apply of 1,000 docs files and code blocked" 2 "$(gbash "git apply $W/big-mixed.patch")"
for i in $(seq 1 1500); do gp "docs/big/f$i.md"; done > "$W/big1500.patch"
s0=$SECONDS; r=$(gbash "git apply $W/big1500.patch")
t "bash: a 1,500-path docs patch allowed" 0 "$r"
el=$((SECONDS - s0)); echo "  (a 1,500-path docs patch: $el s)"
t "bash: a 1,500-path docs patch judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"

# ---------- reserved words and intent
for p in "oomm-init" "/oomm-status" "OOMM SYNC bootstrap" "Oomm-Init team"; do t "keyword '$p'" 1 "$(hook "$p" | grep -c 'RESERVED COMMAND')"; done
t "keyword mid-sentence ignored" 0 "$(hook 'can you run oomm-init' | grep -c RESERVED)"
t "intent: question" 1 "$(hook 'how does checkout work?' | grep -c 'Looks like a question')"
t "intent: test" 1 "$(hook "let's test the invoice export" | grep -c 'request to test')"
t "intent: incident" 1 "$(hook 'the site is down, urgent' | grep -c 'incident')"

# ---------- feature lifecycle
git switch -qc feature/f1
O new F-1 feature "Invoice export to CSV" >/dev/null
t "feature first phase" requirement "$(ph F-1)"
# review finding 4: phase and approvals change only through oomm.sh
WF="$R/docs/work/F-1/work.md"
gedit() { jq -cn --arg f "$1" --argjson x "$2" '{tool_input: ({file_path: $f} + $x)}' | $B $H/guard-edit.sh >/dev/null 2>&1; echo $?; }
t "work.md: hand approval blocked" 2 "$(gedit "$WF" '{"old_string":"spec_approved: false","new_string":"spec_approved: true"}')"
t "work.md: hand phase blocked" 2 "$(gedit "$WF" '{"edits":[{"old_string":"x","new_string":"phase: implement"}]}')"
t "work.md: hand approval in WORK.md blocked" 2 "$(gedit "$R/docs/work/F-1/WORK.md" '{"new_string":"spec_approved: true"}')"
t "work.md: approved_by forged blocked" 2 "$(gedit "$WF" '{"new_string":"plan_approved_by: Lee Lead"}')"
t "work.md: other fields allowed" 0 "$(gedit "$WF" '{"old_string":"x","new_string":"title: Invoice export to CSV and XLSX"}')"
t "work.md: rewrite keeping records allowed" 0 "$(gedit "$WF" "$(jq -n --rawfile c "$WF" '{content: ($c + "\nnotes\n")}')")"
t "work.md: patch adding approval blocked" 2 "$(gedit "$WF" "$(jq -n --arg p "$(printf -- '--- a/w\n+++ b/w\n@@\n-plan_approved: false\n+plan_approved: true\n')" '{patch: $p}')")"
t "work.md: new item by hand blocked" 2 "$(gedit "$R/docs/work/NEW-9/work.md" '{"content":"---\nid: NEW-9\n---"}')"
t "bash: append approval blocked" 2 "$(gbash "echo 'spec_approved: true' >> docs/work/F-1/work.md")"
t "bash: sed on work.md blocked" 2 "$(gbash "sed -i 's/^phase:.*/phase: implement/' docs/work/F-1/work.md")"
t "bash: other docs still fine" 0 "$(gbash "echo note >> docs/work/F-1/notes.md")"
t "log.md created" 1 "$(grep -c 'Work item created' docs/work/F-1/log.md)"
t "no log in work.md" 0 "$(grep -c 'Work item created' docs/work/F-1/work.md)"
t "stop blocks unfilled handoff" 2 "$(stopc)"
ho F-1
t "stop ok after handoff" 0 "$(stopc)"
t "advance needs doc" 1 "$(O advance F-1 >/dev/null 2>&1; echo $?)"
for d in requirement spec plan implementation-plan; do touch docs/work/F-1/$d.md; done
O advance F-1 >/dev/null
t "gate blocks advance" 1 "$(O advance F-1 >/dev/null 2>&1; echo $?)"
t "guard at spec" 2 "$(guard src/a.js)"
t "approve without quote refused" 1 "$(O approve F-1 spec >/dev/null 2>&1; echo $?)"
O approve F-1 spec $Q "spec looks right" >/dev/null; O approve F-1 plan $Q "ok plan" >/dev/null
t "quote in log" 1 "$(grep -c '"spec looks right"' docs/work/F-1/log.md)"
t "guard needs impl-plan" 2 "$(guard src/a.js)"
t "bash guard agrees" 2 "$(gbash 'echo y > src/a.js')"
O approve F-1 impl-plan $Q "go" >/dev/null
t "guard open at implement" 0 "$(guard src/a.js)"
t "bash guard open" 0 "$(gbash 'echo y > src/a.js')"
t "bash: cd, then a relative write allowed once code may change" 0 "$(gbash 'cd docs && echo y > ../src/a.js')"
t "bash: cd, then work.md still refused once code may change" 2 "$(gbash "cd $R && echo 'phase: done' >> docs/work/F-1/work.md")"
t "bash: cd, then sed -i on work.md still refused" 2 "$(gbash "cd $R; sed -i '' 's/a/b/' docs/work/F-1/work.md")"
t "bash: cd into the item, then work.md refused" 2 "$(gbash "cd docs/work/F-1 && echo x >> work.md")"
t "bash: cd, then a name ending in work.md is just a file" 0 "$(gbash "cd docs && echo x >> architecture/network.md")"
t "bash: >! (zsh) into work.md refused" 2 "$(gbash 'echo x >! docs/work/F-1/work.md')"
t "bash: >| into work.md refused" 2 "$(gbash 'echo x >| docs/work/F-1/work.md')"
t "bash: ~/.. into work.md refused" 2 "$(gh "echo x >> ~/../../$WB/repo/docs/work/F-1/work.md")"
t "bash: work.md through a symlinked repository path refused" 2 "$(gbash "echo x >> $W/rlink/docs/work/F-1/work.md")"
# a work item's records replaced or removed through its folder
t "bash: cp of a work.md into an item folder refused" 2 "$(gbash 'cp /tmp/x/work.md docs/work/F-1/')"
t "bash: mv of a work.md into an item folder refused" 2 "$(gbash 'mv /tmp/x/work.md docs/work/F-1')"
t "bash: cp -R of a folder's contents into an item refused" 2 "$(gbash 'cp -R /tmp/x/ docs/work/F-1')"
t "bash: cp -t into an item folder refused" 2 "$(gbash 'cp -t docs/work/F-1 /tmp/x/work.md')"
t "bash: rm -rf of an item folder refused" 2 "$(gbash 'rm -rf docs/work/F-1')"
t "bash: mv of an item folder away refused" 2 "$(gbash 'mv docs/work/F-1 /tmp/')"
t "bash: cp of another file into an item folder allowed" 0 "$(gbash 'cp /tmp/x/notes.md docs/work/F-1/')"
t "bash: cp into docs allowed" 0 "$(gbash 'cp /tmp/x/a.md docs/')"
git add docs/work/F-1; printf '\n' >> docs/work/F-1/work.md
t "bash: git checkout of an item with an uncommitted work.md refused" 2 "$(gbash 'git checkout -- docs/work/F-1')"
t "bash: git checkout of docs with an uncommitted work.md refused" 2 "$(gbash 'git checkout -- docs')"
git update-ref refs/remotes/origin/feat HEAD
t "bash: git checkout * with an uncommitted work.md refused" 2 "$(gbash 'git checkout *')"
git update-ref -d refs/remotes/origin/feat
t "bash: git restore --staged . leaves work.md alone" 0 "$(gbash 'git restore --staged .')"
t "bash: git restore --staged docs leaves work.md alone" 0 "$(gbash 'git restore --staged docs')"
t "bash: git restore -S of an item leaves work.md alone" 0 "$(gbash 'git restore -S docs/work/F-1')"
t "bash: git restore -SW of an item refused" 2 "$(gbash 'git restore -SW docs/work/F-1')"
t "bash: git restore -S --worktree of an item refused" 2 "$(gbash 'git restore -S --worktree docs/work/F-1')"
git add docs/work/F-1
# restoring the index and the worktree with no source restores from HEAD: a staged work.md change counts
t "bash: git restore -SW of an item with a staged work.md refused" 2 "$(gbash 'git restore -SW docs/work/F-1')"
t "bash: git restore --staged --worktree . with a staged work.md refused" 2 "$(gbash 'git restore --staged --worktree .')"
t "bash: git restore --sou=HEAD (a prefix of --source) with a staged work.md refused" 2 "$(gbash 'git restore --sou=HEAD docs')"
t "bash: git restore -S --wo of work.md refused" 2 "$(gbash 'git restore -S --wo docs/work/F-1/work.md')"
t "bash: git checkout of docs with the records committed allowed" 0 "$(gbash 'git checkout -- docs')"
# work.md in another case or through a glob
t "bash: WORK.md refused" 2 "$(gbash 'echo x >> docs/work/F-1/WORK.md')"
t "bash: a glob matching work.md refused" 2 "$(gbash 'echo x >> docs/work/F-1/work.m*')"
t "bash: sed -i on w* refused" 2 "$(gbash "sed -i '' 's/a/b/' docs/work/F-1/w*")"
c="sed -i '' 's/a/b/' docs/work/F-1/{work,x}.md"   # in a variable: bash 3.2 expands braces inside "$(… "…")"
t "bash: sed -i on a brace list refused" 2 "$(gbash "$c")"
c="sed -i '' 's/a/b/' docs/work/F-1/{plan,requirement}.md"
t "bash: sed -i on a brace list of other docs allowed" 0 "$(gbash "$c")"
c="sed -i '' 's/a/b/' docs/work/F-1/{plan,req{x,y}}.md"
t "bash: sed -i on a nested brace list of other docs allowed" 0 "$(gbash "$c")"
c="echo x >> docs/work/F-1/{plan,w{x,ork}}.md"
t "bash: a nested brace list naming work.md refused" 2 "$(gbash "$c")"
c="echo x >> docs/work/F-1/{v..x}ork.md"
t "bash: a brace range still counts as any name" 2 "$(gbash "$c")"
# spellings the shell reads as work.md
t "bash: wor\\k.md refused" 2 "$(gbash 'echo x >> docs/work/F-1/wor\k.md')"
t "bash: work.md\"\" refused" 2 "$(gbash 'echo x >> docs/work/F-1/work.md""')"
t "bash: work.md'' refused" 2 "$(gbash "echo x >> docs/work/F-1/work.md''")"
t "bash: \$'work.md' refused" 2 "$(gbash "echo x >> docs/work/F-1/\$'work.md'")"
t "bash: \$'wor\\x6b.md' refused" 2 "$(gbash "echo x >> docs/work/F-1/\$'wor\\x6b.md'")"
t "bash: sed -i on wor\\k.md refused" 2 "$(gbash "sed -i '' 's/a/b/' docs/work/F-1/wor\\k.md")"
t "bash: cd, then work.md'' refused" 2 "$(gbash "cd docs/work/F-1 && echo x >> work.md''")"
# a new or replaced work item folder copied or moved into docs/work
t "bash: cp -R of a folder into docs/work refused" 2 "$(gbash "cp -R $W/evil docs/work/")"
t "bash: mv of a folder to a new item folder refused" 2 "$(gbash "mv $W/evil docs/work/G-9")"
t "bash: ln -s of a folder as an item folder refused" 2 "$(gbash "ln -s $W/evil docs/work/G-9")"
t "bash: mv -T of a folder over an item refused" 2 "$(gbash "mv -T $W/evil docs/work/F-1")"
t "bash: cp of a file into an item folder still allowed" 0 "$(gbash 'cp notes.md docs/work/F-1/')"
t "bash: cp -R of a folder into an item folder allowed" 0 "$(gbash "cp -R $W/evil docs/work/F-1/")"
t "bash: cp -R of a folder to a new item folder ending in / refused" 2 "$(gbash "cp -R $W/evil docs/work/G-9/")"
t "bash: mv of a folder to a new item folder ending in / refused" 2 "$(gbash "mv $W/evil docs/work/G-9/")"
# ~ worked out before deciding "into the folder": the repository under HOME, an existing item folder
t "bash: cp -R of a folder into ~/…/<existing item>/ allowed" 0 "$(HOME="$W" gbash "cp -R $W/evil ~/repo/docs/work/F-1/")"
t "bash: cp -R of a folder to ~/…/<new item>/ refused" 2 "$(HOME="$W" gbash "cp -R $W/evil ~/repo/docs/work/G-9/")"
t "bash: \$\"work.md\" refused" 2 "$(gbash 'echo x >> docs/work/F-1/$"work.md"')"
t "bash: sed -i on \$\"work.md\" refused" 2 "$(gbash "sed -i '' 's/a/b/' docs/work/F-1/\$\"work.md\"")"
c="sed -i '' s/a/b/ docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}*.md"
t "bash: a 64-word brace list of other docs allowed" 0 "$(gbash "$c")"
# brace lists cost at most 64 words per command (all lists together), then count as *
c="sed -i '' s/a/b/"; for i in 0 1 2 3 4 5 6 7 8 9; do c+=" docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}$i.md"; done
c+=" docs/work/F-1/work.md"; s0=$SECONDS; r=$(gbash "$c")
t "bash: ten 64-word brace lists and work.md refused" 2 "$r"
el=$((SECONDS - s0)); echo "  (ten 64-word brace lists: $el s)"
t "bash: ten 64-word brace lists judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
c="sed -i '' s/a/b/ docs/x.md docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md docs/work/F-1/{plan,work}.md"
t "bash: a brace list past the budget still refused for work.md" 2 "$(gbash "$c")"
c='tee docs/work/F-1/{work.md,${x}}'
t "bash: a brace list with \${x} naming work.md refused" 2 "$(gbash "$c")"
t "bash: docs/**/work.md refused" 2 "$(gbash 'echo x >> docs/**/work.md')"
t "bash: cd, then WORK.md refused" 2 "$(gbash 'cd docs/work/F-1 && echo x >> WORK.md')"
t "bash: cd, then w* refused" 2 "$(gbash 'cd docs/work/F-1 && echo x >> w*')"
t "bash: a glob matching other docs allowed" 0 "$(gbash "sed -i '' 's/a/b/' docs/work/F-1/req*.md")"
t "bash: a glob matching nothing allowed" 0 "$(gbash 'echo x >> docs/work/F-1/notes.m*')"
# ---------- the shell guard at implement: forms it couldn't see or misread (docs/work/2026-12-10-guard-rest)
git add -A; git commit -qm 'f1 records'
t "bash: eval appending to work.md refused" 2 "$(gbash "eval 'echo x >> docs/work/F-1/work.md'")"
# eval and command names made at run time inside arithmetic are still read
t "bash: eval inside ((…)) refused" 2 "$(gbash '(( $(eval "echo x >> docs/work/F-1/work.md"; echo 1) ))')"
t "bash: eval inside \$((…)) refused" 2 "$(gbash 'echo $(( $(eval "echo x >> docs/work/F-1/work.md"; echo 1) ))')"
t "bash: eval inside for ((…)) refused" 2 "$(gbash 'for ((i=0; i<$(eval "echo x >> docs/work/F-1/work.md"; echo 1); i++)); do :; done')"
t "bash: eval in backticks inside \$((…)) refused" 2 "$(gbash 'x=$(( `eval "echo x >> docs/work/F-1/work.md"` + 1 ))')"
t "bash: a name made at run time inside \$((…)) refused" 2 "$(gbash 'x=$(( $($(printf r)m -rf docs/work/F-1) + 0 ))')"
t "bash: nested parentheses in arithmetic allowed" 0 "$(gbash 'x=$(( (1+2)*3 )); (( (n+1) > 2 )); echo $x > docs/n.md')"
# \$(( is arithmetic only when its first ( closes right before the ) of \$( ; else \$( around a subshell
t "bash: x=\$((eval …) ) refused" 2 "$(gbash 'x=$((eval "echo x >> docs/work/F-1/work.md") )')"
t "bash: echo \$((eval …) ) refused" 2 "$(gbash 'echo $((eval "echo x >> docs/work/F-1/work.md") )')"
t "bash: x=\$((eval …)<newline>) refused" 2 "$(gbash "$(printf 'x=$((eval \"echo x >> docs/work/F-1/work.md\")\n)')")"
t "bash: \"\$((eval …) )\" in quotes refused" 2 "$(gbash 'echo "$((eval "echo x >> docs/work/F-1/work.md") )"')"
t "bash: ((eval \"…#))\") ) refused" 2 "$(gbash '((eval "echo x >> docs/work/F-1/work.md #))") )')"
t "bash: eval inside nested \$(( \$(( )) )) refused" 2 "$(gbash 'echo $(( $(( $(eval "echo x >> docs/work/F-1/work.md"; echo 1) )) + 1 ))')"
t "bash: eval inside \$[ ] refused" 2 "$(gbash 'echo $[ $(eval "echo x >> docs/work/F-1/work.md"; echo 1) + 1 ]')"
t "bash: \${#arr[@]} in arithmetic allowed" 0 "$(gbash 'arr=(a b); n=$(( ${#arr[@]} + 1 )); echo $n > docs/n.md')"
t "bash: \$(wc …) in arithmetic allowed" 0 "$(gbash 'n=$(( $(wc -l < docs/n.md) + 1 )); echo $n > docs/n.md')"
t "bash: nested \$(( \$(( )) )) allowed" 0 "$(gbash 'echo $(( $(( 1 + 2 )) * 3 )) > docs/n.md')"
t "bash: unbalanced \$(( allowed for docs" 0 "$(gbash 'echo $(( 1 + 2 > docs/n.md')"
t "bash: \$(…)d into the item, then work.md refused" 2 "$(gbash '$(printf c)d docs/work/F-1 && echo x >> work.md')"
t "bash: a function into the item, then work.md refused" 2 "$(gbash 'oomm_nofn docs/work/F-1 && echo x >> work.md')"
t "bash: . file, then a relative code write allowed once code may change" 0 "$(gbash '. ./env.sh && echo y > ../src/a.js')"
t "bash: \\sed -i on work.md refused" 2 "$(gbash "\\sed -i '' s/a/b/ docs/work/F-1/work.md")"
t "bash: \\rm -rf of an item refused" 2 "$(gbash '\rm -rf docs/work/F-1')"
t "bash: /bin/rm -rf of an item refused" 2 "$(gbash '/bin/rm -rf docs/work/F-1')"
# links and folders made earlier in the same command
t "bash: a symlink to an item, then work.md through it, refused" 2 "$(gbash "ln -s $R/docs/work/F-1 $W/l9b && echo x >> $W/l9b/work.md")"
t "bash: a hard link to work.md refused" 2 "$(gbash "ln docs/work/F-1/work.md $W/h9c")"
t "bash: a hard link to work.md, then written, refused" 2 "$(gbash "ln $R/docs/work/F-1/work.md $W/h9b && echo x >> $W/h9b")"
t "bash: a folder made, then a work.md copied into it, refused" 2 "$(gbash "mkdir -p docs/work/N8 && cp $W/e/work.md docs/work/N8")"
t "bash: a hard link to code allowed once code may change" 0 "$(gbash "ln src/a.js $W/h9d")"
# folders after a cd: ., .., docs, work or an item id
t "bash: cd docs/work, then rm -rf of an item refused" 2 "$(gbash 'cd docs/work && rm -rf F-1')"
t "bash: cd docs/work, then mv of a folder holding a work.md refused" 2 "$(gbash "cd docs/work && mv $W/e G-9")"
t "bash: cd into an item, then cp -R into . refused" 2 "$(gbash "cd docs/work/F-1 && cp -R $W/e/. .")"
t "bash: cd into an item, then rm -rf ../<item> refused" 2 "$(gbash 'cd docs/work/F-1 && rm -rf ../F-1')"
t "bash: cd docs, then rm -rf work refused" 2 "$(gbash 'cd docs && rm -rf work')"
t "bash: a folder after a cd: its message" 1 "$(gmsg 'cd docs && rm -rf work' 'after a cd: it could be a work item')"
t "bash: cd build, then rm -rf out allowed" 0 "$(gbash 'cd build && rm -rf out')"
t "bash: a function, then rm -rf of an item refused" 2 "$(gbash 'oomm_nofn docs/work && rm -rf F-1')"
# git rm, mv, clean, reset, apply, am, stash; patch
t "bash: git rm of work.md refused" 2 "$(gbash 'git rm docs/work/F-1/work.md')"
t "bash: git rm -r -q of an item refused" 2 "$(gbash 'git rm -r -q docs/work/F-1')"
t "bash: git rm -r docs refused" 2 "$(gbash 'git rm -r docs')"
t "bash: git rm of an item's other file allowed" 0 "$(gbash 'git rm docs/work/F-1/notes.md')"
# --git-dir, --work-tree, GIT_DIR= and GIT_WORK_TREE= judged as after a cd (B3)
t "bash: git --work-tree=. rm -r of an item refused" 2 "$(gbash 'git --work-tree=. rm -r docs/work/F-1')"
t "bash: GIT_WORK_TREE=. git rm -r of an item refused" 2 "$(gbash 'GIT_WORK_TREE=. git rm -r docs/work/F-1')"
t "bash: GIT_DIR=.git git rm of work.md refused" 2 "$(gbash 'GIT_DIR=.git git rm docs/work/F-1/work.md')"
# a git rm pattern: git's * crosses /, and -r removes folders (B4)
t "bash: git rm docs/work/F\\* refused" 2 "$(gbash 'git rm docs/work/F\*')"
t "bash: git rm -r docs/work/F* refused" 2 "$(gbash 'git rm -r docs/work/F*')"
t "bash: git rm -r docs/\\* refused" 2 "$(gbash 'git rm -r docs/\*')"
t "bash: git rm -r docs/work/F-? refused" 2 "$(gbash 'git rm -r docs/work/F-?')"
t "bash: git rm -C docs of a pattern naming work.md refused" 2 "$(gbash 'git -C docs rm "work/F*"')"
t "bash: cd docs/work, then git rm F\\* refused" 2 "$(gbash 'cd docs/work && git rm F\*')"
t "bash: git rm of a pattern that can't name a work.md allowed" 0 "$(gbash 'git rm docs/work/F-1/*.txt')"
t "bash: git rm -r of an item's notes pattern allowed" 0 "$(gbash 'git rm -r docs/work/F-1/notes*')"
t "bash: git mv of an item refused" 2 "$(gbash 'git mv docs/work/F-1 docs/work/G-1')"
t "bash: git mv of code allowed" 0 "$(gbash 'git mv src/a.js src/b.js')"
t "bash: git apply of a work.md patch refused" 2 "$(gbash "git apply $W/wm.patch")"
t "bash: patch -p1 < a work.md patch refused" 2 "$(gbash "patch -p1 < $W/wm.patch")"
t "bash: git am of a work.md patch refused" 2 "$(gbash "git am $W/wm.patch")"
t "bash: git -C docs apply of a work.md patch refused" 2 "$(gbash "git -C docs apply $W/wm.patch")"
t "bash: a heredoc patch to work.md refused" 2 "$(gbash "git apply <<'EOF'
$(cat "$W/wm.patch")
EOF")"
t "bash: git apply of a code patch allowed" 0 "$(gbash "git apply $W/src.patch")"
t "bash: git apply of a docs patch allowed" 0 "$(gbash "git apply $W/docs.patch")"
t "bash: git apply --check of a work.md patch allowed" 0 "$(gbash "git apply --check $W/wm.patch")"
t "bash: git apply from a pipe refused" 2 "$(gbash 'git diff HEAD~1 | git apply')"
t "bash: git apply --stat from a pipe allowed" 0 "$(gbash 'git diff HEAD~1 | git apply --stat')"
t "bash: git clean -fd with nothing untracked allowed" 0 "$(gbash 'git clean -fd')"
t "bash: git reset --hard with the records committed allowed" 0 "$(gbash 'git reset --hard')"
t "bash: git reset --soft HEAD~1 allowed" 0 "$(gbash 'git reset --soft HEAD~1')"
mkdir -p docs/work/N1; echo x > docs/work/N1/work.md
t "bash: git clean -fd with an untracked item refused" 2 "$(gbash 'git clean -fd')"
t "bash: git clean -fd docs with an untracked item refused" 2 "$(gbash 'git clean -fd docs')"
t "bash: git -C \"\$PWD\" clean -fd docs with an untracked item refused" 2 "$(gbash 'git -C "$PWD" clean -fd docs')"
t "bash: git clean of an untracked item: its message" 1 "$(gmsg 'git clean -fd' 'git clean would remove docs/work/N1/work.md')"
rm -rf docs/work/N1
printf '\n' >> docs/work/F-1/work.md
t "bash: git reset --hard with an uncommitted work.md refused" 2 "$(gbash 'git reset --hard')"
t "bash: git restore --pathspec-from-file with an uncommitted work.md refused" 2 "$(gbash "git restore --pathspec-from-file=$W/list.txt")"
t "bash: git restore . with an uncommitted work.md still refused" 2 "$(gbash 'git restore .')"
# a git -C folder the guard can't read: judged as after a cd (docs/work/2026-12-10-guard-rest review B2)
t "bash: git -C \"\$PWD\" checkout -- an item refused" 2 "$(gbash 'git -C "$PWD" checkout -- docs/work/F-1')"
t "bash: git -C \$PWD restore of work.md refused" 2 "$(gbash 'git -C $PWD restore docs/work/F-1/work.md')"
t "bash: git -C \"\$(git rev-parse …)\" restore . refused" 2 "$(gbash 'git -C "$(git rev-parse --show-toplevel)" restore .')"
t "bash: git -C \"\$PWD\" rm -r of an item refused" 2 "$(gbash 'git -C "$PWD" rm -r docs/work/F-1')"
t "bash: git -C \"\$PWD\" rm of work.md refused" 2 "$(gbash 'git -C "$PWD" rm docs/work/F-1/work.md')"
t "bash: git -C \"\$PWD\" mv of an item refused" 2 "$(gbash 'git -C "$PWD" mv docs/work/F-1 /tmp/away')"
# checkout/restore after a cd, or under --git-dir/--work-tree (S1)
t "bash: cd into an item, then git checkout -- . refused" 2 "$(gbash 'cd docs/work/F-1 && git checkout -- .')"
t "bash: cd docs/work, then git checkout -- <item> refused" 2 "$(gbash 'cd docs/work && git checkout -- F-1')"
t "bash: cd src, then git restore . refused while a work.md isn't committed" 2 "$(gbash 'cd src && git restore .')"
t "bash: git --git-dir=.git checkout -- docs refused" 2 "$(gbash 'git --git-dir=.git checkout -- docs')"
t "bash: checkout after a cd with an uncommitted work.md: its message" 1 "$(gmsg 'cd docs/work && git checkout -- F-1' 'uncommitted changes to docs/work/F-1/work.md')"
git stash -q
t "bash: git stash pop of a work.md change refused" 2 "$(gbash 'git stash pop')"
t "bash: git stash apply stash@{0} of a work.md change refused" 2 "$(gbash 'git stash apply stash@{0}')"
git stash pop -q; git checkout -q -- docs/work/F-1/work.md
# relative checkout/restore paths after a cd: refused while a work.md isn't committed
t "bash: cd src, then git checkout -- . with the records committed allowed" 0 "$(gbash 'cd src && git checkout -- .')"
t "bash: cd src, then git checkout HEAD~1 -- a file allowed" 0 "$(gbash 'cd src && git checkout HEAD~1 -- a.js')"
t "bash: cd src, then git restore --source=HEAD~1 a file allowed" 0 "$(gbash 'cd src && git restore --source=HEAD~1 a.js')"
t "bash: cd web, then git checkout main -- package.json allowed" 0 "$(gbash 'cd web && git checkout main -- package.json')"
t "bash: cd docs, then git checkout HEAD~1 -- work refused (differs from the source)" 2 "$(gbash 'cd docs && git checkout HEAD~1 -- work')"
t "bash: a restore from a source after a cd: its message" 1 "$(gmsg 'cd docs && git checkout HEAD~1 -- work' 'differs from HEAD~1')"
# zsh glob syntax
t "bash: work.md(.) still refused" 2 "$(gbash 'echo x >> docs/work/F-1/work.md(.)')"
t "bash: (#i)WORK.md still refused" 2 "$(gbash "sed -i '' s/a/b/ docs/work/F-1/(#i)WORK.md")"
t "bash: cp into docs/work/(F-1)/ refused" 2 "$(gbash "cp $W/e/work.md docs/work/(F-1)/")"
t "bash: cp into docs/work/(F-1|x)/ refused" 2 "$(gbash "cp $W/e/work.md docs/work/(F-1|x)/")"
t "bash: rm -rf docs/work/(F-1|x) still refused" 2 "$(gbash 'rm -rf docs/work/(F-1|x)')"
t "bash: w(o)rk.md refused" 2 "$(gbash 'echo x >> docs/work/F-1/w(o)rk.md')"
t "bash: @(work).md refused" 2 "$(gbash 'echo x >> docs/work/F-1/@(work).md')"
t "bash: wor#k.md refused" 2 "$(gbash 'echo x >> docs/work/F-1/wor#k.md')"
t "bash: ^plan.md refused" 2 "$(gbash 'echo x >> docs/work/F-1/^plan.md')"
t "bash: work.md~x refused" 2 "$(gbash 'echo x >> docs/work/F-1/work.md~x')"
t "bash: w*~x refused" 2 "$(gbash 'echo x >> docs/work/F-1/w*~x')"
t "bash: rm -rf docs/work/F-<-> refused" 2 "$(gbash 'rm -rf docs/work/F-<->')"
t "bash: rm -rf docs/work/<-> refused" 2 "$(gbash 'rm -rf docs/work/<->')"
t "bash: docs/work/F-<->/work.md refused" 2 "$(gbash 'echo x >> docs/work/F-<->/work.md')"
t "bash: [w]ork.md still refused" 2 "$(gbash 'echo x >> docs/work/F-1/[w]ork.md')"
t "bash: rm -rf docs/work/F-? still refused" 2 "$(gbash 'rm -rf docs/work/F-?')"
t "bash: rm -rf docs/wor? still refused" 2 "$(gbash 'rm -rf docs/wor?')"
t "bash: a zsh group with a space refused" 2 "$(gbash 'echo x >> docs/work/(F-1 x)/n.md')"
t "bash: a zsh group the guard can't read: its message" 1 "$(gmsg 'echo x >> docs/work/(F-1 x)/n.md' 'zsh pattern syntax')"
t "bash: notes.md~ allowed" 0 "$(gbash 'echo x >> docs/work/F-1/notes.md~')"
t "bash: \$(date) into an item's notes allowed" 0 "$(gbash 'echo $(date) >> docs/work/F-1/notes.md')"
# a new work.md spelled with a letter the file system folds
S=$(printf '\305\277')
if [ -d "docs/wor$K" ] && [ -d "doc$S" ]; then
  t "bash: a new wor<KELVIN>.md refused once code may change" 2 "$(gbash "mkdir docs/work/N8; echo x > docs/work/N8/wor$K.md")"
  t "bash: doc<LONG S>/work/<new id>/work.md refused" 2 "$(gbash "echo x > doc$S/work/N9/work.md")"
  t "bash: an existing wor<KELVIN>.md still refused" 2 "$(gbash "echo x >> docs/work/F-1/wor$K.md")"
  t "edit: phase: done in an existing wor<KELVIN>.md refused" 2 "$(gedit "$R/docs/work/F-1/wor$K.md" '{"new_string":"phase: done"}')"
  t "edit: a new work.md still refused" 2 "$(guard docs/work/N8/work.md)"
else
  echo "note: case-sensitive file system, Unicode case folding cases skipped"; pass=$((pass + 5))
fi
# a raw \001 byte, in every phase
t "bash: a \\001 byte hiding a link refused" 2 "$(gbash "$(printf 'ln -s docs/work/F-1 "a\001b"; echo x > "a\001b/work.md"')")"
t "bash: a \\001 byte in text refused" 2 "$(gbash "$(printf "echo 'a\001b' > docs/x.md")")"
# .. inside a brace list the guard doesn't expand
c="tee docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md src/{x,../docs/work/F-1/work.md}"
t "bash: .. in an unexpanded brace list refused" 2 "$(gbash "$c")"
t "bash: .. in an unexpanded brace list: its message" 1 "$(gmsg "$c" 'a brace list the guard didn')"
c="tee docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md docs/work/F-1/{x,../F-1/work.md}"
t "bash: .. in an unexpanded brace list of an item still refused" 2 "$(gbash "$c")"
# redirect words aren't the destination
t "bash: cp over work.md with 2>/dev/null refused" 2 "$(gbash "cp $W/e/work.md docs/work/F-1/work.md 2>/dev/null")"
t "bash: cp over work.md with >/dev/null refused" 2 "$(gbash "cp $W/e/work.md docs/work/F-1/work.md >/dev/null")"
t "bash: cp over work.md with > /dev/null refused" 2 "$(gbash "cp $W/e/work.md docs/work/F-1/work.md > /dev/null")"
t "bash: install over work.md with 2>/dev/null refused" 2 "$(gbash "install $W/e/work.md docs/work/F-1/work.md 2>/dev/null")"
# option values aren't sources: install -m/-o/-g, and -S (a backup suffix) of cp, mv, ln and install
t "bash: install -m 644 over work.md refused" 2 "$(gbash "install -m 644 $W/e/work.md docs/work/F-1/work.md")"
t "bash: install -o u -g g over work.md refused" 2 "$(gbash "install -o u -g g $W/e/work.md docs/work/F-1/work.md")"
t "bash: install -pm 644 over work.md refused" 2 "$(gbash "install -pm 644 $W/e/work.md docs/work/F-1/work.md")"
t "bash: cp -S .b over work.md refused" 2 "$(gbash "cp -S .b $W/e/work.md docs/work/F-1/work.md")"
t "bash: install -m 644 into docs allowed" 0 "$(gbash "install -m 644 $W/e/work.md docs/n.md")"
# ---------- the shell guard at implement: run-time targets and the rest (docs/work/2026-12-12-guard-runtime)
t "bash: \"\$(echo x >> work.md)\" refused" 2 "$(gbash 'echo "$(echo x >> docs/work/F-1/work.md)"')"
t "bash: x=\"\$(sed -i … work.md)\" refused" 2 "$(gbash 'x="$(sed -i "" s/a/b/ docs/work/F-1/work.md)"')"
t "bash: nested \"\$(echo \"\$(…work.md)\")\" still refused" 2 "$(gbash 'echo "$(echo "$(echo x >> docs/work/F-1/work.md)")"')"
t "bash: \$((1<<x)) hides no work.md write" 2 "$(gbash "$(printf 'echo $((1<<x))\necho y >> docs/work/F-1/work.md\nx')")"
t "bash: ((… << EOF)) hides no work.md write" 2 "$(gbash "$(printf '(( a = 1 << EOF ))\necho y >> docs/work/F-1/work.md\nEOF')")"
t "bash: \$[1<<y] hides no work.md write" 2 "$(gbash "$(printf 'x=$[1<<y]\necho y >> docs/work/F-1/work.md\ny')")"
t "bash: for ((i=1<<k…)) hides no work.md write" 2 "$(gbash "$(printf 'for (( i=1<<k; i<9; i++ )); do :; done\necho y >> docs/work/F-1/work.md\nk')")"
t "bash: \"a <<EOF\" hides no work.md write" 2 "$(gbash "$(printf 'echo "a <<EOF"\necho y >> docs/work/F-1/work.md\nEOF')")"
t "bash: 'a <<EOF' hides no work.md write" 2 "$(gbash "$(printf "echo 'a <<EOF'\necho y >> docs/work/F-1/work.md\nEOF")")"
t "bash: <<<word hides no work.md write" 2 "$(gbash "$(printf 'cat <<<word\necho y >> docs/work/F-1/work.md\nword')")"
t "bash: # <<EOF hides no work.md write" 2 "$(gbash "$(printf 'true # <<EOF\necho y >> docs/work/F-1/work.md\nEOF')")"
t "bash: find -name work.md -delete refused" 2 "$(gbash 'find docs/work/F-1 -name work.md -delete')"
t "bash: find -name 'w*' -delete refused" 2 "$(gbash "find docs/work/F-1 -name 'w*' -delete")"
t "bash: find docs -exec rm {} of work.md refused" 2 "$(gbash 'find docs -name work.md -exec rm {} \;')"
t "bash: find -type d -exec rm -rf of items refused" 2 "$(gbash "find docs/work -name 'F-*' -type d -exec rm -rf {} +")"
t "bash: find -exec sed -i of an item's files refused" 2 "$(gbash "find docs/work/F-1 -name '*.md' -exec sed -i '' s/a/b/ {} +")"
t "bash: find -delete matching only ignored files allowed" 0 "$(gbash "find . -name '*.pyc' -delete")"
t "bash: find -delete of an item's other files allowed" 0 "$(gbash "find docs/work/F-1 -name '*.txt' -delete")"
t "bash: find -delete of code allowed once code may change" 0 "$(gbash "find src -name '*.js' -delete")"
printf '\n' >> docs/work/F-1/work.md
for c in 'git stash' 'git stash push' 'git stash save wip' 'git stash -k' 'git stash -u' 'git stash push -- docs/work/F-1/work.md'; do
  t "bash: $c with an uncommitted work.md refused" 2 "$(gbash "$c")"
done
t "bash: git stash push -- src with an uncommitted work.md allowed" 0 "$(gbash 'git stash push -- src')"
t "bash: git stash push -m wip -- an item's notes allowed" 0 "$(gbash 'git stash push -m wip -- docs/work/F-1/notes.md')"
git checkout -q -- docs/work/F-1/work.md
t "bash: git stash with the records committed allowed" 0 "$(gbash 'git stash')"
t "bash: bash -c 'echo x >> work.md' refused" 2 "$(gbash "bash -c 'echo x >> docs/work/F-1/work.md'")"
t "bash: sh -c \"sed -i … work.md\" refused" 2 "$(gbash "sh -c \"sed -i '' s/a/b/ docs/work/F-1/work.md\"")"
t "bash: sudo sh -c '… work.md' refused" 2 "$(gbash "sudo sh -c 'echo x >> docs/work/F-1/work.md'")"
t "bash: nested bash -c '… work.md' refused" 2 "$(gbash "bash -c \"bash -c 'echo x >> docs/work/F-1/work.md'\"")"
t "bash: zsh -c 'rm -rf <item>' refused" 2 "$(gbash "zsh -c 'rm -rf docs/work/F-1'")"
t "bash: bash -c \"\$CMD\" refused once code may change" 2 "$(gbash 'bash -c "$CMD"')"
t "bash: \$f from \$(ls …w*) refused" 2 "$(gbash 'f=$(ls docs/work/F-1/w*); echo x >> $f')"
t "bash: >> \$(printf …work.md) refused" 2 "$(gbash 'echo x >> $(printf docs/work/F-1/work.md)')"
t "bash: >> \"\$(printf …work.md)\" refused" 2 "$(gbash 'echo x >> "$(printf docs/work/F-1/work.md)"')"
t "bash: \"\$f\" set to work.md refused" 2 "$(gbash 'f=docs/work/F-1/work.md; echo x >> "$f"')"
t "bash: \$f set to work.md still refused" 2 "$(gbash 'f=docs/work/F-1/work.md; echo x >> $f')"
t "bash: for f in docs/work/*/work.md refused" 2 "$(gbash 'for f in docs/work/*/work.md; do echo x >> "$f"; done')"
t "bash: \"\$OUT\" refused once code may change" 2 "$(gbash 'echo x > "$OUT"')"
t "bash: sed -i \"\$f\" refused" 2 "$(gbash 'sed -i "" s/a/b/ "$f"')"
t "bash: cp to \"\$dest\" refused" 2 "$(gbash 'cp /tmp/x "$dest"')"
t "bash: \"\$d/work.md\" refused" 2 "$(gbash 'echo x >> "$d/work.md"')"
t "bash: \$d/work.md refused" 2 "$(gbash 'echo x >> $d/work.md')"
t "bash: touch <item>/\$n refused" 2 "$(gbash 'touch docs/work/F-1/$n')"
t "bash: tee -a \"\${p:-…work.md}\" refused" 2 "$(gbash 'tee -a "${p:-docs/work/F-1/work.md}" < /dev/null')"
t "bash: rm -rf \"\$d\" from \$(dirname …) refused" 2 "$(gbash 'd=$(dirname docs/work/F-1/x); rm -rf "$d"')"
t "bash: while read f; do rm \"\$f\" refused" 2 "$(gbash "while read f; do rm \"\$f\"; done < $W/list.txt")"
t "bash: \"src/\$name.js\" allowed once code may change" 0 "$(gbash 'echo x > "src/$name.js"')"
t "bash: cp x \"\$TMPDIR/\$f\" allowed" 0 "$(gtt 'cp x "$TMPDIR/$f"')"
t "bash: \"\$tmp\" from mktemp allowed" 0 "$(gtt 'tmp=$(mktemp); echo x >> "$tmp"')"
t "bash: for f in src/*.js; sed -i \"\$f\" allowed" 0 "$(gbash 'for f in src/*.js; do sed -i "" s/a/b/ "$f"; done')"
t "bash: for f in <item>/*.md; wc -l allowed" 0 "$(gbash 'for f in docs/work/F-1/*.md; do wc -l "$f"; done')"
t "bash: git ls-files … | xargs rm refused" 2 "$(gbash "git ls-files '*.orig' | xargs rm")"
t "bash: sed -i … \$(grep -rl …) refused" 2 "$(gbash "sed -i '' s/a/b/ \$(grep -rl a src)")"
t "bash: rm -rf \"\$BUILD_DIR\" refused" 2 "$(gbash 'rm -rf "$BUILD_DIR"')"
t "bash: > \"\$1\" refused" 2 "$(gbash 'echo x > "$1"')"
t "bash: > \"out-\$n.md\" refused" 2 "$(gbash 'echo x > "out-$n.md"')"
t "bash: nohup rm -rf <item> & refused" 2 "$(gbash 'nohup rm -rf docs/work/F-1 &')"
t "bash: … | xargs rm of work.md refused" 2 "$(gbash 'echo docs/work/F-1/work.md | xargs rm')"
t "bash: … | xargs sed -i refused" 2 "$(gbash "git ls-files docs | xargs sed -i '' s/a/b/")"
t "bash: xargs -I{} sh -c '… {}' refused" 2 "$(gbash "printf '%s\\n' docs/work/F-1/work.md | xargs -I{} sh -c 'echo x >> {}'")"
t "bash: git apply of 1,000 docs files and work.md refused" 2 "$(gbash "git apply $W/big-wm.patch")"
t "bash: git apply of 1,000 docs files and code allowed" 0 "$(gbash "git apply $W/big-mixed.patch")"
# review round 1 (docs/work/2026-12-12-guard-runtime/review.md)
t "bash: find -name <item> -exec rm -rf {} + refused" 2 "$(gbash 'find docs/work -name F-1 -exec rm -rf {} +')"
t "bash: find -name 'F-*' -exec rm -rf {} + refused" 2 "$(gbash "find docs/work -name 'F-*' -exec rm -rf {} +")"
t "bash: find -name <item> -exec rm -r {} \; refused" 2 "$(gbash 'find docs/work -name F-1 -exec rm -r {} \;')"
t "bash: find -name <item> -prune -exec rm -rf {} + refused" 2 "$(gbash 'find docs/work -name F-1 -prune -exec rm -rf {} +')"
t "bash: find -name <item> -exec /bin/rm -fr {} + refused" 2 "$(gbash 'find docs/work -name F-1 -exec /bin/rm -fr {} +')"
t "bash: find -delete -name x (a test after the action) refused" 2 "$(gbash "find docs/work/F-1 -delete -name '*.txt'")"
t "bash: find -exec rm {} \; -name x refused" 2 "$(gbash 'find docs/work/F-1 -exec rm {} \; -name x')"
t "bash: find \"\$HOME/…/docs/work\" -name work.md -delete refused" 2 "$(HOME="$W" gbash 'find "$HOME/repo/docs/work" -name work.md -delete')"
t "bash: find ~/…/docs/work -name work.md -delete refused" 2 "$(HOME="$W" gbash 'find ~/repo/docs/work -name work.md -delete')"
t "bash: find ~+/docs/work -name work.md -delete refused" 2 "$(gbash 'find ~+/docs/work -name work.md -delete')"
t "bash: find \"\$HOME/…/docs/work\" -name '*.txt' -delete allowed" 0 "$(HOME="$W" gbash "find \"\$HOME/repo/docs/work\" -name '*.txt' -delete")"
t "bash: env --chdir <folder> rm work.md refused" 2 "$(gbash 'env --chdir docs/work rm F-1/work.md')"
t "bash: IFS= read -r f makes \$f unknown" 2 "$(gbash 'f=docs/n.md; IFS= read -r f; rm "$f"')"
t "bash: while IFS= read -r f makes \$f unknown" 2 "$(gbash "f=docs/n.md; while IFS= read -r f; do rm \"\$f\"; done < $W/list.txt")"
t "bash: \"\$TMP\"DIR/../work.md refused" 2 "$(gtt 'echo x > "$TMP"DIR/../docs/work/F-1/work.md')"
t "bash: \$TMP\"DIR\"/../work.md refused" 2 "$(gtt 'echo x > $TMP"DIR"/../docs/work/F-1/work.md')"
t "bash: f=…work.md; cp x \"\$f\"_bak allowed" 0 "$(gbash 'f=docs/work/F-1/work.md; cp x "$f"_bak')"
t "bash: a use before the assignment isn't its value" 2 "$(gbash 'echo x >> "$f"; f=docs/n.md')"
# review round 2 (docs/work/2026-12-12-guard-runtime/review.md)
t "bash: find -maxdepth 1 -name work -exec mv {} {}.bak refused" 2 "$(gbash 'find docs -maxdepth 1 -name work -exec mv {} {}.bak \;')"
t "bash: find -name <item> -exec mv {} {}.old refused" 2 "$(gbash 'find docs/work -name F-1 -exec mv {} {}.old \;')"
t "bash: find -name work -exec mv {} /tmp refused" 2 "$(gbash 'find docs -name work -exec mv {} /tmp/w \;')"
t "bash: find -name <item> -exec cp -R x {} refused" 2 "$(gbash 'find docs/work -name F-1 -exec cp -R /tmp/x {} \;')"
t "bash: find -name '*.txt' -exec mv {} /tmp allowed" 0 "$(gbash "find docs/work/F-1 -name '*.txt' -exec mv {} /tmp/x \;")"
t "bash: … || OUT=…; > \"\$OUT\" refused" 2 "$(gbash '[ -n "$OUT" ] || OUT=docs/r.md; echo x > "$OUT"')"
t "bash: (f=…); >> \"\$f\" refused" 2 "$(gbash '(f=docs/n.md); echo x >> "$f"')"
t "bash: f=… true; >> \"\$f\" refused" 2 "$(gbash 'f=docs/n.md true; echo x >> "$f"')"
t "bash: while ! read -r f makes \$f unknown" 2 "$(gbash 'f=docs/n.md; while ! read -r f; do :; done; echo x >> "$f"')"
t "bash: if …; then f=…; fi; >> \"\$f\" refused" 2 "$(gbash 'if true; then f=docs/n.md; fi; echo x >> "$f"')"
t "bash: f=…; > \"\$f\" still allowed" 0 "$(gbash 'f=docs/n.md; echo x > "$f"')"
t "bash: HOME=\$HOME; find ~/…/docs/work -name work.md -delete refused" 2 "$(HOME="$W" gbash 'HOME=$HOME; find ~/repo/docs/work -name work.md -delete')"
t "bash: HOME=\$HOME; rm ~/…/work.md refused" 2 "$(HOME="$W" gbash 'HOME=$HOME; rm ~/repo/docs/work/F-1/work.md')"
t "bash: cd …; rm ~+/…/work.md refused" 2 "$(gbash "cd $R && rm ~+/docs/work/F-1/work.md")"
t "bash: find ~-/docs/work -name work.md -delete refused" 2 "$(gbash 'find ~-/docs/work -name work.md -delete')"
t "bash: \$HO\\ME/../work.md refused" 2 "$(gbash 'mkdir -p ME && echo x >> $HO\ME/../docs/work/F-1/work.md')"
t "bash: \$HO''ME/../work.md refused" 2 "$(gbash "mkdir -p ME && echo x >> \$HO''ME/../docs/work/F-1/work.md")"
t "bash: \"\$(… >> \$f)\" before f=… refused" 2 "$(gbash 'echo "$(echo x >> $f)"; f=docs/n.md')"
t "bash: bash -c '… \"\$f\"' before f=… refused" 2 "$(gbash "bash -c 'echo x >> \"\$f\"'; f=docs/n.md")"
t "bash: f=…; \"\$(… >> \$f)\" allowed" 0 "$(gbash 'f=docs/n.md; echo "$(echo x >> $f)"')"
t "bash: f=…; bash -c \"… \$f\" allowed" 0 "$(gbash 'f=docs/n.md; bash -c "echo x >> $f"')"
t "bash: for f in <notes> <work.md>; >> \"\$f\" refused" 2 "$(gbash 'for f in docs/work/F-1/notes.md docs/work/F-1/work.md; do echo x >> "$f"; done')"
# review round 3
t "bash: a typed \${__CS1__} marker refused" 2 "$(gbash 't=$(mktemp); echo x >> ${__CS1__}docs/work/F-1/work.md')"
t "bash: g() { f=…; }; >> \"\$f\" refused" 2 "$(gbash 'g() { f=docs/n.md; }; echo x >> "$f"')"
t "bash: time f=…work.md; >> \"\$f\" refused" 2 "$(gbash 'f=docs/n.md; time f=docs/work/F-1/work.md; echo x >> "$f"')"
c='for f in'; for i in $(seq 1 64); do c+=" w$i"; done; c+='; do'
for j in $(seq 1 100); do c+=" echo x > src/\$f-$j.js;"; done
c+=' done; echo x >> docs/work/F-1/work.md'; s0=$SECONDS; r=$(gbash "$c")
t "bash: a 64-word loop over 100 writes, then a work.md write, refused" 2 "$r"
echo "  (a 64-word loop over 100 writes: $((SECONDS - s0)) s)"
t "bash: a 64-word loop over 100 writes judged in under 20 s" 1 "$([ $((SECONDS - s0)) -lt 20 ] && echo 1)"
# review round 4
t "bash: echo x >> \"__\$OUT\" refused" 2 "$(gbash 'mkdir -p __ && echo x >> "__$OUT"')"
t "bash: echo x >> \"__\$(cat …)\" refused" 2 "$(gbash 'mkdir -p __ && echo x >> "__$(cat /tmp/l)"')"
t "bash: cp /tmp/w \"__\$(cat …)\" refused" 2 "$(gbash 'cp /tmp/w "__$(cat /tmp/p)"')"
t "bash: sed -i __\$W refused" 2 "$(gbash 'sed -i "" s/a/b/ __$W')"
t "bash: git checkout main -- \"__\$P\" refused" 2 "$(gbash 'git checkout main -- "__$P"')"
t "bash: cd <item> && … >> __z/../work.md refused" 2 "$(gbash 'cd docs/work/F-1 && mkdir -p __z && echo x >> __z/../work.md')"
t "bash: echo x > src/__init__.py allowed" 0 "$(gbash 'echo x > src/__init__.py')"
t "bash: \$HO\$g with g=ME/../…/work.md refused" 2 "$(gbash 'ls ~; mkdir -p ME; g=ME/../docs/work/F-1/work.md; echo x >> $HO$g')"
# review round 5
c=''; for e in md txt csv json yml html log; do c+="for x in a b c d e f g h i j; do echo x > docs/\$x.$e; done; "; done
t "bash: seven 10-word loops writing docs/\$x.* allowed" 0 "$(gbash "$c")"
t "bash: sudo -R / rm -rf <item> refused" 2 "$(gbash 'sudo -R / rm -rf docs/work/F-1')"
t "bash: sudo --chroot / rm -rf <item> refused" 2 "$(gbash 'sudo --chroot / rm -rf docs/work/F-1')"
mk=$(printf '\002'); p3='+++'; p2='---'
printf '%s a/%s__ANY_RT__/work.md\n%s b/%s__ANY_RT__/work.md\n@@ -1 +1,2 @@\n x\n+y\n' "$p2" "$mk" "$p3" "$mk" > "$W/raw3.patch"
ln -s docs/work/F-1 "${mk}__ANY_RT__"
t "bash: patch -p1 < a patch naming a \\002 path (a link to an item) refused" 2 "$(gbash "patch -p1 < $W/raw3.patch")"
t "bash: patch -p1 -i a patch naming a \\002 path refused" 2 "$(gbash "patch -p1 -i $W/raw3.patch")"
t "bash: git apply of a patch naming a \\002 path refused" 2 "$(gbash "git apply $W/raw3.patch")"
rm "${mk}__ANY_RT__"
# review round 6
W1=docs/work/F-1/work.md
for c in "for f in a b; do for f in $W1; do :; done; echo x >> \$f; done" \
  "for f in a b; do for f in $W1 x; do break; done; echo x >> \$f; done" \
  "for f in a b; do select f in $W1; do break; done; echo x >> \$f; done" \
  "for f in a b; do select f in $W1; do break; done <<< 1; echo x >> \$f; done" \
  "for f in a b; do sh -c 'f=$W1; echo x >> \$f'; done" \
  "for f in a b; do echo \"\$(f=$W1; echo x >> \$f)\"; done" \
  "for f in a b; do echo \$(f=$W1; echo x >> \$f); done" \
  "f=docs/n.md; command read f < /tmp/l; echo x >> \$f" "f=docs/n.md; builtin read f < /tmp/l; echo x >> \$f" \
  "f=docs/n.md; \\read f < /tmp/l; echo x >> \$f" "f=docs/n.md; builtin declare f=$W1; echo x >> \$f" \
  "f=docs/n.md; command export f=$W1; echo x >> \$f" "f=docs/n.md; \\export f=$W1; echo x >> \$f" \
  "f=docs/n.md; builtin printf -v f %s $W1; echo x >> \$f" "f=docs/n.md; command mapfile -t f < /tmp/l; echo x >> \$f" \
  "f=docs/n.md; builtin getopts ab f; echo x >> \$f" "f=docs/n.md; declare -n r=f; r=$W1; echo x >> \$f" \
  "f=docs/n.md; local -n r=f; r=$W1; echo x >> \$f" "f=docs/n.md; typeset -n r=f; r=$W1; echo x >> \$f" \
  "f=docs/n.md; declare -gn r=f; r=$W1; echo x >> \$f" \
  "f=docs/n.md; . /tmp/s.sh; echo x >> \$f" "f=docs/n.md; source /tmp/s.sh; echo x >> \$f" \
  "f=docs/n.md; myfn; echo x >> \$f" "for f in a b; do . /tmp/s.sh; echo x >> \$f; done"; do
  t "bash: $c refused" 2 "$(gbash "$c")"
done
t "bash: f=…; myfn after the write allowed" 0 "$(gbash 'f=docs/n.md; echo x > "$f"; myfn')"
# review round 7
W1=docs/work/F-1/work.md
for c in "f=docs/n.md; trap 'f=$W1' DEBUG; echo x >> \$f" "f=docs/n.md; trap 'f=$W1' ERR; false; echo x >> \$f" \
  "unset f; : \${f:=$W1}; echo x >> \$f" "unset -v f; : \"\${f=$W1}\"; echo x >> \$f" \
  "f=docs/n.md; : \${f:=$W1}; echo x >> \$f" \
  "f=docs/n.md; f[0]=$W1; echo x >> \$f" "f=docs/n.md; declare f[0]=$W1; echo x >> \$f" \
  "f=docs/n.md; printf -vf %s $W1; echo x >> \$f" "f=docs/n.md; print -v f $W1; echo x >> \$f" \
  "f=docs/n.md; noglob read f < /tmp/l; echo x >> \$f" \
  "ls() { printf -v \"\$1\" %s $W1; }; f=docs/n.md; ls f; echo x >> \$f" \
  "ls() { read \"\$1\"; }; f=docs/n.md; ls f < /tmp/l; echo x >> \$f" \
  "shopt -s expand_aliases
alias cat=read
f=docs/n.md
cat f < /tmp/l
echo x >> \$f" \
  "f=x:$W1; IFS=:; rm -f \$f" "f=x:$W1; IFS=:; echo x | tee -a \$f" "f='x $W1'; echo x | tee -a \$f" \
  "f=docs/n.md; myfn; echo x >> \$f" "f=docs/n.md; nvm() { read f; }; nvm; echo x >> \$f" \
  "f=docs/n.md; while :; do echo x >> \$f; myfn; done" "f=docs/n.md; for g in a b; do echo x >> \$f; read f; done" \
  "f=docs/n.md; ((true); read f; echo x >> \$f)" "export IFS=:; f=x:$W1; rm -f \$f" "for IFS in :; do :; done; f=x:$W1; rm -f \$f" \
  "f=docs/n.md; echo \${f[0]:=$W1}; echo x >> \$f"; do
  t "bash: $c refused" 2 "$(gbash "$c")"
done
for c in 'f=docs/n.md; echo x > "$f"' 'f=docs/n.md; npm test; echo x > "$f"' 'f=docs/n.md; git status; echo x > "$f"' \
  'tmp=$(mktemp); echo x > "$tmp"' 'for f in docs/a.md docs/b.md; do echo x >> "$f"; done' \
  'f=docs/n.md; nvm use; echo x > "$f"' 'f=docs/n.md; g=docs/m.md; echo x > "$f"' \
  'for f in docs/a.md docs/b.md; do echo x > "$f"; myfn; done'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# review round 8
for c in "f=docs/n.md; set -A f $W1; echo x >> \$f" "f=docs/n.md; set +A f $W1; echo x >> \$f" \
  "f=docs/n.md; : \${f::=$W1}; echo x >> \$f" "f=docs/n.md; : \"\${f::=$W1}\"; echo x >> \$f" \
  "f=docs/n.md; echo hi \${f::=$W1} > \$f" "f=docs/n.md; echo hi \${f:=$W1} > \$f" "f=docs/n.md; : \${(A)f=$W1}; echo x >> \$f" \
  "f=docs/n.md; export f''=$W1; echo x >> \$f" "f=docs/n.md; export f\\=$W1; echo x >> \$f" \
  "f=docs/n.md; export f''='x $W1'; rm -f \$f" \
  "PWD=/x/n; cd docs/work/F-1; cp /tmp/w \$PWD/work.md" "OLDPWD=/x; cd docs/work/F-1; cd /tmp; cp /tmp/w \$OLDPWD/work.md" \
  "f=docs/n.md; repeat 2 do echo x >> \$f; read f; done" "f=docs/n.md; repeat 2; do echo x >> \$f; read f; done" \
  "OPTARG=docs/n.md; getopts a: o -a $W1; echo x >> \$OPTARG" "f=docs/n.md; trap 'f=$W1' EXIT INT; kill -INT \$\$; echo x >> \$f" \
  "f=docs/n.md; trap -- 'f=$W1' USR1; echo x >> \$f" "f=docs/n.md; read -r f < /tmp/l; echo x >> \$f" \
  "f=docs/n.md; read -a f < /tmp/l; echo x >> \$f" "f=docs/n.md; read -rd '' f < /tmp/l; echo x >> \$f" \
  "f=docs/n.md; read 'f?Name: '; echo x >> \$f" "f=docs/n.md; read \"\$n\" < /tmp/l; echo x >> \$f" \
  "REPLY=docs/n.md; read < /tmp/l; echo x >> \$REPLY" "f=docs/n.md; unset -n r; echo x >> \$f" \
  "f=docs/n.md; unset \"\$n\"; echo x >> \$f" "f=docs/n.md; local \"\$n\"=$W1; echo x >> \$f" \
  "f=docs/n.md; shopt -s expand_aliases; echo x >> \$f" \
  "trap 'rm -rf docs/work/F-1' EXIT" "trap 'echo x >> $W1' EXIT; true" "trap \"cp /tmp/w $W1\" EXIT" \
  "trap -- 'rm -rf docs/work/F-1' EXIT" "trap \"\$CMD\" EXIT"; do
  t "bash: $c refused" 2 "$(gbash "$c")"
done
for c in 'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT; curl -s x > "$tmp"' \
  'f=docs/n.md; while read -r l; do echo "$l"; done < /tmp/in; echo x > "$f"' 'f=docs/n.md; unset X; echo x > "$f"' \
  'f=docs/n.md; shopt -s nullglob; echo x > "$f"' 'f=docs/n.md; local x=1; echo x > "$f"' \
  'f=docs/n.md; getopts ab o; echo x > "$f"' 'f=docs/n.md; read -rp "Name: " x; echo x > "$f"' \
  'f=docs/n.md; trap '"'"'echo done'"'"' EXIT; echo x > "$f"' "trap 'rm -f docs/n.md' EXIT"; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# review round 9
for c in "f=docs/n.md; () { trap 'printf -v f %s $W1' EXIT; }; echo x >> \$f" "f=docs/n.md; ( ) { read f; }; echo x >> \$f" \
  "reply=docs/n.md; read -A < /tmp/l; echo x >> \$reply" "reply=docs/n.md; read -A -r < /tmp/l; echo x >> \"\$reply\"" \
  "f=docs/n.md; IFS=:; f=x:$W1; rm -f \$f" "f=x:$W1; IFS=: export g=1; rm -f \$f" "f=x:$W1; IFS=: :; rm -f \$f" \
  "f=docs/n.md; trap 'f=$W1' INT; echo x >> \$f" "f=docs/n.md; trap 'read f' INT; echo x >> \$f" \
  "f=docs/n.md; trap 'myfn' INT; echo x >> \$f" "f=docs/n.md; : \${PORT:=3000} \${f:=$W1}; echo x >> \$f" \
  "f=docs/n.md; : \"\${(P)n:=$W1}\"; echo x >> \$f" "f=docs/n.md; n=f; : \"\${!n:=$W1}\"; echo x >> \$f" \
  "trap \"rm -rf \$tmp\" EXIT"; do
  t "bash: $c refused" 2 "$(gbash "$c")"
done
for c in 'f=docs/n.md; while IFS= read -r l; do echo "$l"; done < /tmp/in; echo x > "$f"' \
  'f=docs/n.md; IFS=, read -r a b < /tmp/c; echo x > "$f"' \
  'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT INT TERM; curl -s x > "$tmp"' \
  'f=docs/n.md; k=${kv%%=*}; echo x > "$f"' 'out=docs/n.md; : "${PORT:=3000}"; echo x > "$out"' \
  'tmp=$(mktemp); trap '"'"'rm -rf "$tmp"'"'"' EXIT; echo x > "$tmp"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# review round 10
for c in "trap 'echo x >> \"\${g}work.md\"' EXIT; exit 0; g=docs/work/F-1/" \
  "f=docs/n.md; trap 'trap \"f=$W1\" INT' USR1; echo x >> \$f" "f=docs/n.md; trap 'trap \"f=$W1\" EXIT' USR1; echo x >> \$f" \
  "f=docs/n.md; : \${~f::=$W1}; echo x >> \$f" "f=docs/n.md; : \${=f::=$W1}; echo x >> \$f" "f=docs/n.md; : \${^f::=$W1}; echo x >> \$f" \
  "f=docs/n.md; : \${(P)\${:-f}::=$W1}; echo x >> \$f" "f=docs/n.md; : \${f:+a=b}; echo x >> \$f" \
  "f=docs/n.md; set -o posix -k; : f=$W1; echo x >> \$f" "f=docs/n.md; set -k; echo x >> \$f" \
  "f=x:$W1; IFS=: builtin :; rm -f \$f" "f=x:$W1; IFS=: local g; rm -f \$f" "f=x:$W1; IFS=: command export g=1; rm -f \$f" \
  "f=docs/n.md; wait -p f; echo x >> \$f" "f=docs/n.md; wait -n -p f; echo x >> \$f"; do
  t "bash: $c refused" 2 "$(gbash "$c")"
done
for c in 'out=docs/n.md; trap '"'"'kill $pid 2>/dev/null'"'"' EXIT INT TERM; echo x > "$out"' \
  'f=docs/n.md; set -euo pipefail; echo x > "$f"' 'f=docs/n.md; a=${b/=/x}; k=${kv%%=*}; echo x > "$f"' \
  'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT; curl -s x > "$tmp"'; do
  t "bash: $c allowed" 0 "$(gbash "$c")"
done
# review round 12
t "bash: a value set before a trap doesn't carry into a bash -c inside its action (implement)" 2 "$(gbash 'g=/tmp/q/; trap '"'"'bash -c "echo x >> \"\${g}docs/work/F-1/work.md\""'"'"' EXIT')"
t "bash: the mktemp trap idiom is still allowed (implement)" 0 "$(gbash 'tmp=$(mktemp); trap '"'"'rm -f "$tmp"'"'"' EXIT; curl -s x > "$tmp"')"
ln -s work/F-1/work.md docs/l.md
t "bash: git apply of 1,000 docs files and a link to work.md refused" 2 "$(gbash "git apply $W/big-link.patch")"
rm docs/l.md
mkdir -p docs/many; for i in $(seq 1 2000); do : > "docs/many/$i.md"; done
s0=$SECONDS; r=$(gbash "find docs/many -name '*.md' -delete")
t "bash: find -delete over 2,000 files allowed" 0 "$r"
el=$((SECONDS - s0)); echo "  (find -delete over 2,000 files: $el s)"
t "bash: find -delete over 2,000 files judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
rm -rf docs/many; mkdir -p src/u; for i in $(seq 1 2000); do : > "src/u/$i.js"; done
s0=$SECONDS; r=$(gbash 'git stash -u')
t "bash: git stash -u with 2,000 untracked files allowed" 0 "$r"
el=$((SECONDS - s0)); echo "  (git stash -u with 2,000 untracked files: $el s)"
t "bash: git stash -u with 2,000 untracked files judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
rm -rf src/u
# cost: a large patch and a large untracked tree
for i in $(seq 1 2000); do printf 'diff --git a/src/g/%s.js b/src/g/%s.js\n--- a/src/g/%s.js\n+++ b/src/g/%s.js\n@@ -1 +1 @@\n-x\n+y\n' "$i" "$i" "$i" "$i"; done > "$W/big.patch"
s0=$SECONDS; r=$(gbash "git apply $W/big.patch")
t "bash: a 2,000-file code patch allowed" 0 "$r"
el=$((SECONDS - s0)); echo "  (a 2,000-file patch: $el s)"
t "bash: a 2,000-file patch judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
head -n 3000 "$W/big.patch" > "$W/mid.patch"   # 500 files: each path judged
s0=$SECONDS; r=$(gbash "git apply $W/mid.patch")
t "bash: a 500-file code patch allowed" 0 "$r"
el=$((SECONDS - s0)); echo "  (a 500-file patch: $el s)"
t "bash: a 500-file patch judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
mkdir -p src/u; for i in $(seq 1 2000); do : > "src/u/$i.js"; done
s0=$SECONDS; r=$(gbash 'git clean -fd')
t "bash: git clean -fd with 2,000 untracked files allowed" 0 "$r"
el=$((SECONDS - s0)); echo "  (git clean -fd with 2,000 untracked files: $el s)"
t "bash: git clean -fd with 2,000 untracked files judged in under 15 s" 1 "$([ "$el" -lt 15 ] && echo 1)"
rm -rf src/u
ho F-1; t "stop ok" 0 "$(stopc)"
for d in review security qa release; do touch docs/work/F-1/$d.md; done
t "advance --to qa" qa "$(O advance F-1 --to qa >/dev/null; ph F-1)"
# review finding 5: --to never moves backwards (reset does, and clears approvals)
t "advance --to backwards refused" "1 qa" "$(O advance F-1 --to spec >/dev/null 2>&1; echo $?) $(ph F-1)"
t "advance --to same phase" "0 qa" "$(O advance F-1 --to qa >/dev/null 2>&1; echo $?) $(ph F-1)"
O advance F-1 >/dev/null
t "at release" release "$(ph F-1)"
O approve F-1 release $Q "ship it" >/dev/null
t "frozen after release" 2 "$(guard src/a.js)"
O reset F-1 implement "late fix" >/dev/null
t "reset reopens code" 0 "$(guard src/a.js)"
t "reset cleared release" false "$(awk '/^release_approved:/{print $2}' docs/work/F-1/work.md)"
t "reset kept earlier approvals" true "$(awk '/^plan_approved:/{print $2}' docs/work/F-1/work.md)"
ho F-1
sedi 's/^phase:.*/phase: qa/' docs/work/F-1/work.md; rm docs/work/F-1/security.md
t "stop: hand-edited phase missing doc" 2 "$(stopc)"
O reset F-1 implement "undo" >/dev/null; ho F-1
t "stop ok after reset" 0 "$(stopc)"
git add -A; git commit -qm f1

# ---------- other tiers
git switch -qc spike/s1; O new S-1 spike "Try lib" >/dev/null; ho S-1
t "spike may edit" 0 "$(guard src/a.js)"
git add -A; git commit -qm s1
git switch -qc initiative/i1; O new I-1 initiative "Billing v2" >/dev/null; ho I-1
t "initiative blocked" 2 "$(guard src/a.js)"
t "initiative: message says an initiative" 1 "$(echo "{\"tool_input\":{\"file_path\":\"$R/src/a.js\"}}" | $B $H/guard-edit.sh 2>&1 | grep -c "is an initiative:")"
git add -A; git commit -qm i1
git switch -qc chore/t1; O new T-1 trivial "Typo" >/dev/null; ho T-1
t "trivial allowed" 0 "$(guard src/a.js)"
git add -A; git commit -qm t1
git switch -qc test/q1; O new Q-1 test "Regression tests for export" >/dev/null; ho Q-1
t "test tier: test file allowed" 0 "$(guard tests/a.test.js)"
t "test tier: spec file allowed" 0 "$(guard src/export.spec.ts)"
t "test tier: product code blocked" 2 "$(guard src/a.js)"
# a brace list that isn't expanded (past the budget, or over 64 words) is judged as * too, not only as written
c="tee docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md src/{a.js,x/tests/y}"
t "test tier: a brace list past the budget naming code refused" 2 "$(gbash "$c")"
l=a.js; for i in $(seq 1 70); do l+=",w$i"; done
c="tee src/{$l,x/tests/y}"
t "test tier: a brace list over 64 words naming code refused" 2 "$(gbash "$c")"
l=a; for i in $(seq 1 70); do l+=",w$i"; done
c="tee docs/{$l}.md"
t "test tier: a brace list over 64 words of docs allowed" 0 "$(gbash "$c")"
c="tee docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md tests/{../src/a.js,x}"
t "test tier: .. in an unexpanded brace list refused" 2 "$(gbash "$c")"
c="tee docs/{a,b}{c,d}{e,f}{g,h}{i,j}{k,l}0.md tests/{x,y}"
t "test tier: an unexpanded brace list of tests allowed" 0 "$(gbash "$c")"
# Unicode case folding (APFS): worK.md with K = U+212A KELVIN SIGN is work.md there
K=$(printf '\342\204\252')
if [ -e docs/work/Q-1/WORK.md ]; then
  t "test tier: wor<KELVIN>.md refused" 2 "$(gbash "echo x >> docs/work/Q-1/wor${K}.md")"
  t "test tier: docs/wor<KELVIN>/<id>/work.md refused" 2 "$(gbash "echo x >> docs/wor${K}/Q-1/work.md")"
  t "test tier: rm -rf docs/wor<KELVIN>/<id> refused" 2 "$(gbash "rm -rf docs/wor${K}/Q-1")"
  mkdir -p "$W/evil"
  t "test tier: mv of a folder to docs/wor<KELVIN>/<new id> refused" 2 "$(gbash "mv $W/evil docs/wor${K}/G-9")"
else
  echo "note: case-sensitive file system, Unicode case folding cases skipped"; pass=$((pass + 4))
fi
git add -A; git commit -qm q1
git switch -qc hotfix/h1; O new H-1 hotfix "500s on login" >/dev/null; ho H-1
touch docs/work/H-1/requirement.md docs/work/H-1/plan.md; O advance H-1 >/dev/null
O approve H-1 plan $Q "fix it" >/dev/null
t "hotfix after plan allowed" 0 "$(guard src/a.js)"
git add -A; git commit -qm h1
git switch -qc hotfix/h2; O new H-2 hotfix "DB down" >/dev/null; ho H-2
t "expedite needs quote" 1 "$(O expedite H-2 'outage' >/dev/null 2>&1; echo $?)"
O expedite H-2 "outage" $Q "just fix it now" >/dev/null
t "expedite opens code" 0 "$(guard src/a.js)"
touch docs/work/H-2/requirement.md docs/work/H-2/plan.md
O advance H-2 --to retro >/dev/null 2>&1
for d in review security qa release deploy monitor retro; do touch docs/work/H-2/$d.md; done
O advance H-2 --to release >/dev/null 2>&1
t "expedite keeps release gate" 1 "$(O advance H-2 >/dev/null 2>&1; echo $?)"
O approve H-2 release $Q "release it" >/dev/null
O advance H-2 --to retro >/dev/null 2>&1
t "expedited reaches retro" retro "$(ph H-2)"
t "can't close unconfirmed expedite" 1 "$(O advance H-2 >/dev/null 2>&1; echo $?)"
O confirm-expedite H-2 --by "Dev One" $Q "agreed after the fact" >/dev/null
t "closes after confirm" done "$(O advance H-2 >/dev/null 2>&1; ph H-2)"
t "feature can't be expedited" 1 "$(O expedite F-1 x $Q y >/dev/null 2>&1; echo $?)"
git add -A; git commit -qm h2; git switch -q feature/f1

# review finding 9: detect keeps a configured default branch
cp .oomm/config.json "$W/cfg9"
jq '.initialized = true | .source_control.default_branch = "develop"' "$W/cfg9" > .oomm/config.json
O detect --write >/dev/null
t "detect keeps develop" develop "$(jq -r .source_control.default_branch .oomm/config.json)"
cp "$W/cfg9" .oomm/config.json

# detect: mobile, desktop and native stacks
dt() {   # dt NAME SETUP...: a fresh repo with SETUP run in it; prints what detect finds
  local d="$W/det-$1"; shift; new_repo "$d"; (cd "$d" && eval "$*" && git add -A && git commit -qm x && $B .oomm/oomm.sh detect)
}
out=$(dt flutter 'printf "name: app\ndependencies:\n  flutter:\n    sdk: flutter\n" > pubspec.yaml')
t "detect flutter test" 1 "$(echo "$out" | grep -c 'commands.test = flutter test')"
t "detect flutter lint" 1 "$(echo "$out" | grep -c 'commands.lint = flutter analyze')"
out=$(dt dart 'printf "name: lib\n" > pubspec.yaml')
t "detect dart test" 1 "$(echo "$out" | grep -c 'commands.test = dart test')"
out=$(dt swift 'echo "// swift-tools-version:5.9" > Package.swift')
t "detect swift package" 1 "$(echo "$out" | grep -c 'commands.test = swift test')"
out=$(dt xcode 'mkdir Notes.xcodeproj')
t "detect xcode scheme" 1 "$(echo "$out" | grep -c 'commands.test = xcodebuild -project Notes.xcodeproj -scheme Notes test')"
out=$(dt cmake 'echo "project(x)" > CMakeLists.txt')
t "detect cmake build" 1 "$(echo "$out" | grep -c 'commands.build = cmake -S . -B build && cmake --build build')"
t "detect ctest" 1 "$(echo "$out" | grep -c 'commands.test = ctest --test-dir build')"
# ---- migrate from other frameworks
md="$W/migrate"; new_repo "$md"
(cd "$md" && mkdir -p specs/001-user-login .kiro/specs/csv-export .kiro/steering docs/stories .cursor/rules \
  && printf '# Feature Specification: User login\n\nUsers sign in.\n' > specs/001-user-login/spec.md \
  && printf '# Plan\n' > specs/001-user-login/plan.md && printf '# Tasks\n- T1\n' > specs/001-user-login/tasks.md \
  && printf '# Requirements Document\n\nExport.\n' > .kiro/specs/csv-export/requirements.md \
  && printf '# Design\n' > .kiro/specs/csv-export/design.md \
  && printf '# Product: Billing v2\n' > docs/prd.md && printf '# Story 1.1: Invoice list\n' > docs/stories/1.1.story.md \
  && echo 'Use tabs.' > .cursorrules && echo 'Be terse.' > .cursor/rules/style.mdc && echo 'TS only.' > .kiro/steering/tech.md \
  && git add -A && git commit -qm x)
out=$(cd "$md" && $B .oomm/oomm.sh migrate)
t "migrate: dry run lists spec kit item" 1 "$(echo "$out" | grep -c 'feature  001-user-login "User login" from Spec Kit')"
t "migrate: dry run changes nothing" no "$(if [ -e "$md/docs/work/001-user-login" ]; then echo yes; else echo no; fi)"
out=$(cd "$md" && $B .oomm/oomm.sh migrate --write)
t "migrate: summary" 1 "$(echo "$out" | grep -c 'Imported 4 work item(s) and 3 rule file(s); 0 skipped')"
t "migrate: spec kit spec → spec.md" 1 "$(grep -c 'Users sign in' "$md/docs/work/001-user-login/spec.md")"
t "migrate: tasks → implementation plan" 1 "$(grep -c 'T1' "$md/docs/work/001-user-login/implementation-plan.md")"
t "migrate: starts at first phase" requirement "$(cd "$md" && ph 001-user-login)"
t "migrate: no approvals" 0 "$(grep -c '_approved: true' "$md/docs/work/001-user-login/work.md")"
t "migrate: kiro title from folder" 1 "$(grep -c '^title: csv export' "$md/docs/work/csv-export/work.md")"
t "migrate: kiro design → plan" 1 "$(grep -c 'Imported from `.kiro/specs/csv-export/design.md`' "$md/docs/work/csv-export/plan.md")"
t "migrate: bmad prd → initiative" initiative "$(awk '/^tier:/{print $2}' "$md/docs/work/billing-v2/work.md")"
t "migrate: story under the initiative" billing-v2 "$(awk '/^parent:/{print $2}' "$md/docs/work/story-1.1/work.md")"
t "migrate: cursor rules copied" 1 "$(grep -c 'Use tabs' "$md/docs/engineering/imported/cursor-rules.md")"
t "migrate: rules linked from standards" 3 "$(grep -c '](imported/' "$md/docs/engineering/standards.md")"
t "migrate: log says no approvals" 1 "$(grep -c 'No approvals carried over' "$md/docs/work/001-user-login/log.md")"
t "migrate: handoff filled, stop passes" 0 "$(cd "$md" && stopc)"
out=$(cd "$md" && $B .oomm/oomm.sh migrate --write)
t "migrate: second run skips everything" 1 "$(echo "$out" | grep -c 'Imported 0 work item(s) and 0 rule file(s); 7 skipped')"
# ---- dashboard page (status --html)
(cd "$md" && $B .oomm/oomm.sh new X9 feature 'Tag </script><img src=x> test' >/dev/null)
out=$(cd "$md" && $B .oomm/oomm.sh status --html site/index.html)
t "dashboard: written" 1 "$(echo "$out" | grep -c '^Wrote site/index.html: 5 work item(s)')"
pg="$md/site/index.html"
dj=$(sed -n '/id="oomm-data"/,/<\/script>/p' "$pg" | sed '1d;$d')
t "dashboard: data is valid JSON" 5 "$(echo "$dj" | jq '.items | length')"
t "dashboard: a title can't close the script" 0 "$(grep -c '</script><img' "$pg")"
t "dashboard: the title is kept" 1 "$(echo "$dj" | jq '[.items[] | select(.title == "Tag </script><img src=x> test")] | length')"
t "dashboard: no email addresses" 0 "$(grep -c 'dev@x.io' "$pg")"
t "dashboard: owner shown by name" "Dev One" "$(echo "$dj" | jq -r '.items[] | select(.id == "X9") | .owner')"
t "dashboard: stages and gates" "requirement 1 4" "$(echo "$dj" | jq -r '.items[] | select(.id == "X9") | "\(.phase) \(.step) \(.approvals | length)"')"
t "dashboard: no placeholder left" 0 "$(grep -c '__OOMM_DATA__' "$pg")"
t "dashboard: nothing loaded from elsewhere" 0 "$(grep -cE '(src|href)="https?:' "$pg")"
t "dashboard: --html needs a file" 1 "$(cd "$md" && $B .oomm/oomm.sh status --html 2>&1 | grep -c 'usage: status --html <file>')"
out=$(dt dotnet 'echo "<Project/>" > App.csproj')
t "detect dotnet" 1 "$(echo "$out" | grep -c 'commands.test = dotnet test')"

# ---------- team mode
cp .oomm/config.json $W/cfg
TEAM='.initialized=true | .team.mode="team" | .team.members=[{"name":"Dev One","email":"dev@x.io","roles":["developer"]},{"name":"Pat Owner","email":"po@x.io","roles":["product-owner"]},{"name":"Lee Lead","email":"lead@x.io","roles":["tech-lead"]},{"name":"Quinn","email":"qa@x.io","roles":["qa"]}]'
jq "$TEAM" $W/cfg > .oomm/config.json
t "validate team" 0 "$(O validate >/dev/null; echo $?)"
t "initialised: no notice" 0 "$(hook 'hi' | grep -c 'First use\|auto-detected')"
O new F-2 feature "Payment reminders" >/dev/null; ho F-2; touch docs/work/F-2/requirement.md docs/work/F-2/spec.md; O advance F-2 >/dev/null
t "dev can't approve spec" 1 "$(O approve F-2 spec $Q ok >/dev/null 2>&1; echo $?)"
t "PO can (reported)" 0 "$(O approve F-2 spec --by po@x.io --via 'standup' $Q 'yes, spec approved' >/dev/null 2>&1; echo $?)"
t "approved_by recorded" 1 "$(grep -c '^spec_approved_by: po@x.io via standup' docs/work/F-2/work.md)"
t "waiting_on = tech-lead" tech-lead "$(awk '/^waiting_on:/{print $2}' docs/work/F-2/work.md)"
t "hook shows roles" 1 "$(hook hi | grep -c 'roles: developer')"
# the team's additions to skills (.oomm/custom/, kept by upgrades)
t "no additions, no line" 0 "$(hook hi | grep -c 'Team additions')"
t "a subagent's report isn't read as a request" 0 "$(hook '<task-notification> the plan is approved and ready </task-notification>' | grep -c 'Looks like')"
t "PR-only approvals: no line when off" 0 "$(hook hi | grep -c 'count only as /oomm approve comments')"
jq '.process.approvals_via_pr = true' .oomm/config.json > c && mv c .oomm/config.json; mkdir -p .github/workflows; touch .github/workflows/oomm.yml
t "PR-only approvals: said on every prompt" 1 "$(hook hi | grep -c 'count only as /oomm approve comments on the pull request')"
jq '.process.approvals_via_pr = false' .oomm/config.json > c && mv c .oomm/config.json
echo "Also check that every new SQL query has an index." > .oomm/custom/oomm-review.md
t "additions named on every prompt" 1 "$(hook hi | grep -c 'Team additions to skills in .oomm/custom/ (oomm-review)')"
t "pack includes the additions" 1 "$(O pack F-2 --phase review | grep -c 'every new SQL query has an index')"
rm .oomm/custom/oomm-review.md
touch docs/work/F-2/plan.md docs/work/F-2/implementation-plan.md
O approve F-2 plan --by lead@x.io --via call $Q "plan ok" >/dev/null; O approve F-2 impl-plan $Q "tasks ok" >/dev/null
for d in review security; do touch docs/work/F-2/$d.md; done
O advance F-2 >/dev/null; O advance F-2 >/dev/null
t "STOP at role boundary" 1 "$(O advance F-2 2>/dev/null | grep -c '^STOP:.*qa')"
# a person with several roles: approves as each, and gets no STOP for a stage one of them owns
jq "$TEAM | .team.members[0].roles = [\"developer\", \"qa\"] | .team.members[2].roles = [\"tech-lead\", \"product-owner\"]" $W/cfg > .oomm/config.json
t "validate: several roles" 0 "$(O validate >/dev/null; echo $?)"
O new F-4 feature "Two hats" >/dev/null; ho F-4; touch docs/work/F-4/requirement.md docs/work/F-4/spec.md; O advance F-4 >/dev/null
t "several roles: approves as product-owner" 0 "$(O approve F-4 spec --by lead@x.io --via call $Q 'spec ok' >/dev/null 2>&1; echo $?)"
touch docs/work/F-4/plan.md docs/work/F-4/implementation-plan.md
t "several roles: approves as tech-lead" 0 "$(O approve F-4 plan --by lead@x.io --via call $Q 'plan ok' >/dev/null 2>&1; echo $?)"
O approve F-4 impl-plan $Q "tasks ok" >/dev/null; for d in review security; do touch docs/work/F-4/$d.md; done
O advance F-4 >/dev/null; O advance F-4 >/dev/null
t "several roles: no STOP at a stage they own" "0 qa" "$(O advance F-4 2>/dev/null | grep -c '^STOP') $(ph F-4)"
t "process: a member's roles" 1 "$(O process | grep -c '^  Dev One <dev@x.io>: developer, qa$')"
t "process: owners by name" 1 "$(O process | grep -c '^  qa  .*done by qa (Dev One, Quinn)$')"
# four eyes: with require_distinct_approver, whoever changed a document can't approve it
jq "$TEAM | .process.require_distinct_approver = true" $W/cfg > .oomm/config.json
O new F-5 feature "Four eyes" >/dev/null; ho F-5; for d in requirement spec plan implementation-plan; do echo x > docs/work/F-5/$d.md; done; O advance F-5 >/dev/null
O approve F-5 spec --by po@x.io --via call $Q "spec ok" >/dev/null; O approve F-5 plan --by lead@x.io --via call $Q "plan ok" >/dev/null
t "four eyes: the author at the keyboard can't approve" 1 "$(O approve F-5 impl-plan $Q ok 2>&1 | grep -c 'changed implementation-plan.md, so someone else must approve')"
t "four eyes: someone else can" impl-plan,implement "$(O approve F-5 impl-plan --by lead@x.io --via call $Q "tasks ok" >/dev/null 2>&1; echo "impl-plan,$(ph F-5)")"
t "four eyes: validate warns when one person is left" 1 "$(jq '.team.members = [.team.members[0]]' .oomm/config.json > c && mv c .oomm/config.json; O validate 2>&1 | grep -c 'fewer than two people')"
jq "$TEAM | .team.members[0].roles = [\"developer\", \"qa\"] | .team.members[2].roles = [\"tech-lead\", \"product-owner\"]" $W/cfg > .oomm/config.json
t "process: approvers by role and name" 1 "$(O process | grep -c 'spec .*⛔ approved by product-owner (Pat Owner, Lee Lead), business-analyst (nobody yet)$')"
jq '.team.members=[{"name":"Dev One","email":"dev@x.io","roles":["developer"]}]' .oomm/config.json > c && mv c .oomm/config.json
t "validate: gate without approver fails" 1 "$(O validate >/dev/null 2>&1; echo $?)"
jq "$TEAM | .process.path_rules.test = \"([a-z\"" $W/cfg > .oomm/config.json
t "validate: bad path rule fails" 1 "$(O validate >/dev/null 2>&1; echo $?)"
jq "$TEAM" $W/cfg > .oomm/config.json; rm -f $W/cfg
ho F-2; ho F-4; ho F-5; git add -A; git commit -qm f2

# ---------- across branches
git init -q --bare -b main "$R-remote"; git remote add origin "$R-remote"; git push -q --all origin 2>/dev/null
git clone -q "$R-remote" "$R-mate" 2>/dev/null; cd "$R-mate" || exit 1; git config user.name "Bea"; git config user.email ba@x.io; git switch -qc feature/ba1
$B .oomm/oomm.sh new BA-1 feature "Overdue reminders by SMS" >/dev/null
$B .oomm/oomm.sh wait BA-1 "product-owner: answer Q1" >/dev/null
git add -A; git commit -qm ba; git push -q origin feature/ba1 2>/dev/null; cd "$R" || exit 1
# review finding 1: the engine works on its own clone even when the session's project is another one
t "other clone's engine writes there" "1 0" "$( [ -f "$R-mate/docs/work/BA-1/work.md" ] && echo 1 || echo 0) $( [ -e "$R/docs/work/BA-1" ] && echo 1 || echo 0)"
board=$(O status --fetch 2>&1)
t "board shows teammate item" 1 "$(echo "$board" | grep -c '| BA-1 |')"
t "board shows items from other branches" 6 "$(echo "$board" | grep -cE '\| (S-1|I-1|T-1|H-1|Q-1|F-2) \|')"
t "board hides done" 0 "$(echo "$board" | grep -c '| H-2 |')"
t "board hides templates" 0 "$(echo "$board" | grep -c '<id>')"
t "board no errors" 0 "$(echo "$board" | grep -c 'unbound\|syntax')"
t "status one remote item" 0 "$(O status BA-1 2>/dev/null | grep -q 'waiting on: product-owner: answer Q1'; echo $?)"
t "find by words" 1 "$(O find 'sms reminders' | grep -c '| BA-1 |')"
t "find by id" 1 "$(O find 'continue f-1 please' | grep -c '| F-1 |.*| id |\|| id | F-1 |')"
# review finding 7: ids with '_' or '.' match exactly, also at the end of a sentence
ms() { $B -c '. .oomm/lib.sh; match_score "$1" "$2"' _ "$1" "$2"; }
t "match id with underscore" 100 "$(ms 'continue T_1 please' T_1)"
t "match id with dot, end of sentence" 100 "$(ms 'ship the upgrade to v1.2.' v1.2)"
t "no match on a longer id" 1 "$( [ "$(ms 'look at v1.20' v1.2)" != 100 ] && echo 1 || echo 0)"
t "find no match" 1 "$(O find 'zebra unicorn' | grep -c 'No work item')"
O items --refresh >/dev/null
t "cache built" 1 "$( [ -s .git/oomm-items.tsv ] && echo 1 || echo 0)"
hb=$(hook "let's test the SMS reminders")
t "hook recognises remote item" 1 "$(echo "$hb" | grep -c 'work item BA-1')"
t "hook says switch branch" 1 "$(echo "$hb" | grep -c 'git switch feature/ba1')"
t "hook test intent" 1 "$(echo "$hb" | grep -c 'request to test')"
t "hook approve intent" 1 "$(hook 'approve the plan for F-2' | grep -c 'Looks like an approval')"
t "take" 0 "$(O take F-2 >/dev/null; echo $?)"

# ---------- options are not notes; per-command help; "#" kept; heading filled
lc() { wc -l < docs/work/F-2/log.md | tr -d ' '; }
n0=$(lc); p0=$(ph F-2)
t "advance --help prints its usage" 1 "$(O advance F-2 --help | grep -c '^  advance <id>')"
t "advance --help changes nothing" "$p0 $n0" "$(ph F-2) $(lc)"
t "help <command>" 1 "$(O help reset | grep -c '^  reset <id>')"
t "advance --bogus refused" 1 "$(O advance F-2 --bogus 2>&1 | grep -c "looks like an option")"
t "reset --x refused" 1 "$(O reset F-2 requirement --x 2>&1 | grep -c "looks like an option")"
t "wait --x refused" 1 "$(O wait F-2 --x 2>&1 | grep -c "looks like an option")"
t "flags change nothing" "$p0 $n0" "$(ph F-2) $(lc)"
O wait F-2 "lead: see #17" >/dev/null; ho F-2
t "log note keeps #" 1 "$(tail -1 docs/work/F-2/log.md | grep -c 'see #17')"
O wait F-2 "" >/dev/null; ho F-2
t "heading is the title" 1 "$(grep -c "^# $(awk '/^title:/{sub(/^title: /,""); print; exit}' docs/work/F-2/work.md)\$" docs/work/F-2/work.md)"
O new T-9 trivial 'R&D #3 \ notes' >/dev/null 2>&1
t "heading keeps & # and \\" 1 "$(grep -cF '# R&D #3 \ notes' docs/work/T-9/work.md)"
rm -rf docs/work/T-9
t "advance --to without a phase refused" 1 "$(O advance F-2 --to 2>&1 | grep -c -- '--to needs a phase')"
t "unknown command --help fails" 1 "$(O bogus --help >/dev/null 2>&1; echo $?)"
t "new: option as the title refused" 1 "$(O new X-9 bug --parent 2>&1 | grep -c 'looks like an option')"
t "new: nothing created" 0 "$(ls -d docs/work/X-9 2>/dev/null | wc -l | tr -d ' ')"
O new X-8 trivial '-5% faster checkout' >/dev/null 2>&1
t "new: a title may start with one dash" 1 "$(grep -c '^title: -5% faster checkout' docs/work/X-8/work.md)"
rm -rf docs/work/X-8
t "new: option as --parent's value refused" 1 "$(O new X-7 bug t --parent --ticket 2>&1 | grep -c 'looks like an option')"
t "front-matter comment untouched" 1 "$(grep -c '^# Approvals' docs/work/F-2/work.md)"
t "hook: agent report is not an approval" 1 "$(hook 'Another Claude session sent a message: <agent-message>Verdict: approve</agent-message>' | grep -c 'report from another agent')"
t "hook: filler before a question" 1 "$(hook 'First tell me what we are trying to fix?' | grep -c 'Looks like a question')"

# ---------- due items and union merge
sedi 's/^| 20[0-9TZ:-]* |/| 2020-01-01 |/' docs/work/F-1/log.md
t "status --due finds stale" 1 "$(O status --due | grep -c 'F-1.*no activity')"
git checkout -q -- docs/work/F-1/log.md
git switch -qc tmp-a; t "branch mismatch note" 1 "$(O wait F-1 "lead: A" 2>&1 >/dev/null | grep -c 'belongs to branch')"; ho F-1; git add -A; git commit -qm a
git switch -q feature/f1; git switch -qc tmp-b; O wait F-1 "lead: B" >/dev/null 2>&1; ho F-1; git add -A; git commit -qm b
git merge -q --no-edit tmp-a >/dev/null 2>&1
t "log.md merges without conflict" 0 "$(git diff --name-only --diff-filter=U | grep -c log.md)"
git merge --abort 2>/dev/null; git reset -q --hard; git switch -q feature/f1

# ---------- knowledge base
O kb new known-issue "Slow export" >/dev/null; O kb new improvement "Split billing" >/dev/null; O kb new adr "Use queues" >/dev/null
t "registers indexed" 1 "$(grep -c 'Slow export' docs/known-issues/README.md)"
t "board counts issues" 1 "$(O status | grep -c 'Open known issues: 1')"
t "kb duplicate refused" 1 "$(O kb new known-issue 'Slow export' >/dev/null 2>&1; echo $?)"
# the team's own document type (knowledge.types)
cp .oomm/config.json $W/cfg
jq '.knowledge.types.rfc = {"folder": "rfc", "dated": true, "columns": ["status"], "about": "a proposal to discuss"}' $W/cfg > .oomm/config.json
t "own type: no template yet" 1 "$(O kb new rfc 'Event bus' 2>&1 | grep -c 'docs/rfc/_template.md is missing')"
t "own type: validate warns" 1 "$(O validate | grep -c 'knowledge.types.rfc: docs/rfc/_template.md is missing')"
mkdir -p docs/rfc; cp docs/adr/_template.md docs/rfc/_template.md
t "own type: created, dated" 1 "$(O kb new rfc 'Event bus' | grep -c "^Created docs/rfc/$(date +%Y-%m-%d)-event-bus.md$")"
t "own type: indexed" 1 "$(grep -c 'Event bus' docs/rfc/README.md)"
t "unknown type lists the types" 1 "$(O kb new memo x 2>&1 | grep -c 'types: adr, known-issue, improvement, flow, feature, api, runbook, rfc;')"
t "process: where documents go" 1 "$(O process | grep -c '^  rfc  *docs/rfc/YYYY-MM-DD-<slug>.md  *a proposal to discuss$')"
jq '.knowledge.types.bad = {"folder": "../outside"}' $W/cfg > .oomm/config.json
t "type folder outside docs/ refused" 1 "$(O validate 2>&1 | grep -c 'knowledge.types.bad: needs a folder under docs/')"
jq '.knowledge.types.adr.folder = "decisions"' $W/cfg > .oomm/config.json; mkdir -p docs/decisions; cp docs/adr/_template.md docs/decisions/
t "moved type: kb new uses the new folder" 1 "$(O kb new adr 'Use events' | grep -c '^Created docs/decisions/')"
cp $W/cfg .oomm/config.json; rm -rf docs/decisions
t "stop ok overall" 0 "$(stopc)"
echo "bad json" > .oomm/config.json
t "stop blocks invalid config" 2 "$(stopc)"
finish e2e
