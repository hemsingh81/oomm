#!/usr/bin/env bash
# PreToolUse hook (Bash). Closes the gap where files are changed through the shell instead of the
# Edit and Write tools. It recognises the common forms (redirection into a file, sed -i / perl -i,
# tee, cp, mv, rm, touch, truncate, patch, git apply/am/checkout/restore/stash pop) and applies the
# same rule as guard-edit.sh to each target. Git-ignored files (build output, node_modules) and
# temporary files are always allowed. Anything it can't parse is allowed: it's a guard rail, not a
# sandbox; AGENTS.md forbids working around it.
set -uo pipefail
# shellcheck source=../lib.sh
. "$(dirname "$0")/../lib.sh"

command -v jq >/dev/null || exit 0
input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
[ -n "$cmd" ] || exit 0
git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1 || exit 0

# Drop heredoc bodies. Quoted words that look like paths lose their quotes ("src/a.js" -> src/a.js), so
# quoting a file name doesn't hide it; other quoted text becomes '_Q_', so "a -> b" isn't read as a
# redirect (and an empty '' stays empty: BSD sed -i '' has one).
scan=$(printf '%s\n' "$cmd" | awk '
  skip { t = $0; gsub(/^[ \t]+/, "", t); if (t == delim) skip = 0; next }
  { line = $0
    if (match(line, /<<-?[ \t]*["'"'"']?[A-Za-z_][A-Za-z0-9_]*/)) {
      d = substr(line, RSTART, RLENGTH); gsub(/^<<-?[ \t]*["'"'"']?/, "", d); delim = d; skip = 1
    }
    print line }' | awk -v RS='\001' '
  # Walk the whole command (one record: a quoted string may span lines, like a commit message) keeping
  # track of quotes; replace every quoted string as a whole.
  function flush(q, body) {
    if (body == "") return q q
    if (body ~ /^[A-Za-z0-9_.\/@:+,=-]+$/) return body
    return q "_Q_" q
  }
  { out = ""; q = ""; body = ""
    n = length($0)
    for (i = 1; i <= n; i++) {
      c = substr($0, i, 1)
      if (q == "") {
        # a comment (# at the start of a word) runs to the end of its line: quotes in it are not quotes
        if (c == "#" && (i == 1 || substr($0, i - 1, 1) ~ /[ \t\n;&|(]/)) {
          e = index(substr($0, i), "\n"); if (e == 0) break; i = i + e - 2; continue
        }
        if (c == "\\" && i < n) { out = out c substr($0, i + 1, 1); i++; continue }
        if (c == "\047" || c == "\"") { q = c; body = ""; continue }
        out = out c
      } else if (q == "\"" && c == "\\" && i < n) { body = body substr($0, i + 1, 1); i++
      } else if (c == q) { out = out flush(q, body); q = ""
      } else { body = body c }
    }
    if (q != "") out = out flush(q, body)   # unterminated: treat what is there as quoted text
    print out }')

# Variables set earlier in the same command (d=docs/work/X; cat > $d/a.md) are replaced by their values,
# so the real path is checked. Only plain values; anything else stays as written (and is checked as written).
while IFS= read -r asg; do
  [ -n "$asg" ] || continue
  name=${asg%%=*}; value=${asg#*=}   # letters, digits and ./@:+,_- only: safe inside the sed below
  scan=$(printf '%s\n' "$scan" | sed -E "s#\\\$\\{$name\\}#$value#g; s#\\\$$name([^A-Za-z0-9_]|\$)#$value\\1#g")
done < <(printf '%s\n' "$scan" | grep -oE '(^|[;&|[:space:]])[A-Za-z_][A-Za-z0-9_]*=[A-Za-z0-9_./@:+,-]+' | sed -E 's/^[;&|[:space:]]//')

# Fast path: nothing here can write a file.
grep -Eq '(>|(^|[;&|[:space:]])(sed|perl)[[:space:]].*-[a-z]*i|(^|[;&|[:space:](])(tee|cp|mv|rm|touch|truncate|patch|install|ln)[[:space:]]|git[[:space:]]+(apply|am|checkout|restore|stash))' <<<"$scan" || exit 0

# A cd (or pushd, popd) anywhere in the command means the shell may no longer be where the command
# started, and the guard can't tell where it is: the cd may not run, may fail, may run in a child process
# (env cd) or may go somewhere else (CDPATH). So every relative target, ~ paths included (~+ is the
# folder after the cd), is then judged as "could be any file" (__ANY_CD__: like __ANY__, with its own
# message); absolute ones are judged as written. Spellings the shell reads as cd (\cd, c\d, cd'',
# cd${IFS}x, {cd,x}) count too, and so does a cd to the folder the command already runs in. Not covered:
# a cd inside eval, a backtick or a shell function, or one built by expansion ($x"d").
emit() {   # emit TARGET AFTER_CD
  [ -n "$1" ] || return 0
  case "$1" in
    __ANY__ | /*) echo "$1" ;;
    "'_Q_'" | '"_Q_"') echo "__ANY__" ;;
    work.md | */work.md) if $2; then echo "__WORKMD_CD__"; else echo "$1"; fi ;;   # still refused in every phase
    *) if $2; then echo "__ANY_CD__"; else echo "$1"; fi ;;
  esac
}
list_targets() {
  local after_cd=false
  # Spellings: join backslash-newlines, drop backslashes and empty quotes, then look for the word next
  # to anything that isn't part of a name (cd${IFS}x, {cd,x}, ${x:-cd}, cd>/dev/null).
  printf '%s\n' "$scan" | awk '{ if (sub(/\\$/, "")) printf "%s", $0; else print }' \
    | sed -e 's/\\//g' -e "s/''//g" -e 's/""//g' \
    | grep -Eq '(^|[^A-Za-z0-9_./%])(cd|pushd|popd)([^A-Za-z0-9_./-]|$)' && after_cd=true
  printf '%s\n' "$scan" | tr ';&|()' '\n\n\n\n\n' | while IFS= read -r part; do
    set -f   # never expand globs in the command being parsed (this loop runs in a subshell)
    set -- $part
    # wrappers and shell keywords before the command (then sed -i …, do rm …, time cp …)
    while [ $# -gt 0 ]; do case "$1" in sudo | command | builtin | env | *=* | if | then | else | elif | do | while | until | "{" | "!" | time) shift ;; *) break ;; esac; done
    verb=${1:-}; [ $# -gt 0 ] && shift
    {
    # redirections: > file and >> file (not >&2)
    printf '%s\n' "$part" | grep -oE '[0-9]?>>?[[:space:]]*[^[:space:]&>|;<]+' | sed -E 's/^[0-9]?>>?[[:space:]]*//'
    case "$verb" in
      sed | perl)
        case " $* " in
          *" -i"* | *" -pi"* | *" -ni"* | *" --in-place"*)
            # The first operand is the script unless -e/-f gave it; the rest are files. BSD `sed -i ''`
            # has an empty suffix argument right after -i.
            has_e=false; for a in "$@"; do case "$a" in -e | -f | --expression | --file) has_e=true ;; -[!-]*e) [ "$verb" = perl ] && has_e=true ;; esac; done
            script_seen=$has_e; skip=false; prev=""
            for a in "$@"; do
              if $skip; then skip=false; prev=$a; continue; fi
              case "$a" in
                -e | -f | --expression | --file) skip=true ;;
                -[!-]*e) [ "$verb" = perl ] && skip=true ;;   # perl -pie 'code'
                -*) ;;
                "''" | '""') [ "$prev" = "-i" ] || script_seen=true ;;   # BSD empty suffix, or an empty script
                "'_Q_'" | '"_Q_"') if $script_seen; then echo "__ANY__"; else script_seen=true; fi ;;   # the script, or a name we can't read
                *) if $script_seen; then echo "$a"; else script_seen=true; fi ;;
              esac
              prev=$a
            done ;;
        esac ;;
      tee | touch | truncate | rm) for a in "$@"; do case "$a" in -* | "''" | '""') ;; "'_Q_'" | '"_Q_"') echo "__ANY__" ;; *) echo "$a" ;; esac; done ;;
      cp | mv | install | ln) [ $# -gt 0 ] && eval "echo \"\${$#}\"" ;;
      patch) echo "__ANY__" ;;
      git)
        case "${1:-}" in
          apply | am) echo "__ANY__" ;;
          stash) case "${2:-}" in pop | apply) echo "__ANY__" ;; esac ;;
          checkout | restore)
            sub=$1; shift; dd=false; skipb=false; first=true
            for a in "$@"; do
              if $skipb; then skipb=false; continue; fi
              case "$a" in --) dd=true; continue ;; -b | -B | --orphan | -s | --source) if $dd; then echo "$a"; else skipb=true; fi; continue ;; -*) $dd || continue ;; esac
              if $after_cd; then   # after a cd: only checkout's first operand may be a branch or commit; anything else could be a file
                if $first && ! $dd && [ "$sub" = checkout ] && [ ! -e "$ROOT/$a" ] && [ ! -e "$a" ] && git -C "$ROOT" rev-parse --verify -q "$a^{commit}" >/dev/null 2>&1; then first=false; continue; fi
                first=false; echo "$a"; continue
              fi
              if [ -f "$ROOT/$a" ] || [ -f "$a" ] || [ -d "$a" ]; then echo "$a"; fi
            done ;;
        esac ;;
    esac
    } | while IFS= read -r t; do emit "$t" "$after_cd"; done
  done | grep -vE '^(/dev/|&|$)' | sort -u
}
targets=$(list_targets)
[ -n "$targets" ] || exit 0

reasons=""
while IFS= read -r t; do
  case "$t" in "" | "''" | '""' | "'_Q_'" | '"_Q_"') continue ;; esac
  if [ "$t" = "__ANY__" ]; then
    why=$(edit_allowed "__any_code_file__") || reasons+="- this command can change code:"$'\n'"$why"$'\n'
    continue
  fi
  if [ "$t" = "__WORKMD_CD__" ]; then
    reasons+="- a work.md after a cd: change a work item's phase and approvals with .oomm/oomm.sh, and its other parts with the file edit tool, not the shell (if it isn't a work item's, write it as an absolute path)."$'\n'
    continue
  fi
  if [ "$t" = "__ANY_CD__" ]; then
    why=$(edit_allowed "__any_code_file__") || reasons+="- a relative path after a cd: the guard can't tell which file it names, so it counts as code. Write it as an absolute path ($ROOT/…); that is not a work-around:"$'\n'"$why"$'\n'
    continue
  fi
  case "$t" in /tmp/* | /private/tmp/* | /var/folders/* | "${TMPDIR:-/nonexistent}"*) continue ;; esac
  case "$t" in /*) abs=$t ;; *) abs="$PWD/$t" ;; esac
  abs=$(normpath "$abs")
  case "$abs" in "$ROOT"/*) ;; *) continue ;; esac
  rel=$(relpath "$abs")
  if grep -Eq '^docs/work/[^/]+/work\.md$' <<<"$rel"; then
    reasons+="- $rel: change a work item's phase and approvals with .oomm/oomm.sh, and its other parts with the file edit tool, not the shell."$'\n'
    continue
  fi
  if git -C "$ROOT" check-ignore -q -- "$rel" 2>/dev/null || git -C "$ROOT" check-ignore -q -- "$rel/" 2>/dev/null; then continue; fi
  why=$(edit_allowed "$rel") || reasons+="- $rel:"$'\n'"$why"$'\n'
done <<<"$targets"

[ -z "$reasons" ] && exit 0
block "Blocked: this shell command changes files the Oomm process doesn't allow yet on branch '$(current_branch)'.
$reasons
Don't work around this with another command or tool; finish the missing step first, or ask the user."
