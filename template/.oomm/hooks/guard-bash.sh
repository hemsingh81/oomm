#!/usr/bin/env bash
# PreToolUse hook (Bash). Closes the gap where files are changed through the shell instead of the
# Edit and Write tools. It recognises the common forms (redirection into a file, including >|, >!, >>|
# and >&file; sed -i / perl -i; tee, cp, mv (its sources too), rm, touch, truncate, patch, git
# apply/am/checkout/restore/stash pop) and applies the same rule as guard-edit.sh to each target, judged
# where the shell will really write it: ~ is the home folder, symlinks and other spellings of the
# repository are resolved, a cp/mv into a folder writes <folder>/<name>, a glob is also judged by the
# files it matches, and a folder by what it holds (one holding work items' records is refused, the
# repository folder counts as code). Git-ignored files (build output, node_modules) and temporary files
# are always allowed. Anything it can't parse is allowed: it's a guard rail, not a sandbox; AGENTS.md
# forbids working around it.
set -uo pipefail
# shellcheck source=../lib.sh
. "$(dirname "$0")/../lib.sh"

command -v jq >/dev/null || exit 0
input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
[ -n "$cmd" ] || exit 0
git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1 || exit 0
# A \001 byte is the parser's record separator below: a command holding one could hide a target, so it
# counts as "could change any file" (and the rest is still read, with the byte as a space).
ANY_BYTE=false
case "$cmd" in *$'\001'*) ANY_BYTE=true; cmd=$(printf '%s' "$cmd" | tr '\001' ' ') ;; esac

# Drop heredoc bodies. Quoted words that look like paths lose their quotes ("src/a.js" -> src/a.js), so
# quoting a file name doesn't hide it; other quoted text becomes '_Q_', so "a -> b" isn't read as a
# redirect (and an empty '' stays empty: BSD sed -i '' has one). $'…' (escapes the guard doesn't decode) is
# read like '…' when it has no backslash, else it becomes $'_Q_': a name the guard can't read.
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
    if (ansi && index(body, "\\")) return "$\047_Q_\047"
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
        if (c == "\047" || c == "\"") {
          ansi = (c == "\047" && substr(out, length(out)) == "$" && substr(out, length(out) - 1, 1) != "\\")
          if (ansi) out = substr(out, 1, length(out) - 1)
          # $"…" (a locale string) is read as "…"
          if (c == "\"" && substr(out, length(out)) == "$" && substr(out, length(out) - 1, 1) != "\\") out = substr(out, 1, length(out) - 1)
          q = c; body = ""; continue
        }
        out = out c
      } else if (q == "\"" && c == "\\" && i < n) { body = body substr($0, i + 1, 1); i++
      } else if (ansi && c == "\\" && i < n) { body = body c substr($0, i + 1, 1); i++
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
$ANY_BYTE || grep -Eq '(>|(^|[;&|[:space:]])(sed|perl)[[:space:]].*-[a-z]*i|(^|[;&|[:space:](])(tee|cp|mv|rm|touch|truncate|patch|install|ln)[[:space:]]|git[[:space:]]+(apply|am|checkout|restore|stash))' <<<"$scan" || exit 0

# Redirect forms the split below would cut (it splits at | and &): >| and >! (clobber) become >, zsh's >>|
# and >>! become >>, and >&file (stdout and stderr into a file) becomes > file. >&2, 2>&1 and >&- stay.
scan=$(printf '%s\n' "$scan" | sed -E 's/>>[|!]/>>/g; s/>[|!]/>/g; s/>&([[:space:]]*)([^0-9[:space:]-])/> \2/g')

# A cd (or pushd, popd) anywhere in the command means the shell may no longer be where the command
# started, and the guard can't tell where it is: the cd may not run, may fail, may run in a child process
# (env cd) or may go somewhere else (CDPATH). So every relative target (~+ too: it's the folder after the
# cd) is then judged as "could be any file" (__ANY_CD__: like __ANY__, with its own message), or refused
# in every phase when its name could be a work.md (__WORKMD_CD__: WORK.md, w*, *); absolute ones and ~/…
# are judged as written. Spellings the shell reads as cd (\cd, c\d, cd'', cd${IFS}x, {cd,x}) count too,
# and so does a cd to the folder the command already runs in. Not covered: a cd inside eval, a backtick
# or a shell function, or one built by expansion ($x"d").
#
# ~, ~/…, $HOME and ${HOME}/… are the home folder, unless HOME is unset or not absolute, or the command
# could change it (it names HOME other than as $HOME or ${HOME}): then any file. ~user and ~- are any file.
HOME_OK=false
case "$scan" in *'~'* | *HOME*)
  case "${HOME:-}" in /*)
    printf '%s\n' "$cmd" | sed -e 's/\${HOME}//g' -e 's/\$HOME//g' | grep -Eq '(^|[^A-Za-z0-9_])HOME([^A-Za-z0-9_]|$)' || HOME_OK=true ;;
  esac ;;
esac
emit() {   # emit TARGET AFTER_CD [KIND] -> "TARGET" or "TARGET<tab>KIND", with ~ and markers worked out
  local t=$1 k=${3:+$'\t'$3} last
  # the name the shell reads: wor\k.md, work.md"" and work.md'' are work.md
  case "$t" in *\\* | *"''"* | *'""'*) t=$(printf '%s' "$t" | sed -e 's/\\\(.\)/\1/g' -e "s/''//g" -e 's/""//g') ;; esac
  [ -n "$t" ] || return 0
  # a name the guard can't read ($'\x77…'): any file, and its unread part could be any name (*)
  case "$t" in *"\$'_Q_'"*)
    if $2; then printf '__ANY_CD__%s\n' "$k"; else printf '__ANY__%s\n' "$k"; fi
    t=${t//"\$'_Q_'"/*} ;;
  esac
  case "$t" in
    '~' | '$HOME' | '${HOME}') if $HOME_OK; then t=$HOME; else t=__ANY__; fi ;;
    # shellcheck disable=SC2088  # matching the literal words ~/ and $HOME/ that the command carries
    '~/'* | '$HOME/'* | '${HOME}/'*) if $HOME_OK; then t="${HOME%/}/${t#*/}"; else t=__ANY__; fi ;;
    '~+' | '~+/'*) if $2; then t=__ANY_CD__; else t="$PWD${t#\~+}"; fi ;;
    '~'*) if $2; then t=__ANY_CD__; else t=__ANY__; fi ;;
  esac
  case "$t" in
    __ANY__ | __ANY_CD__ | /*) ;;
    "'_Q_'" | '"_Q_"') t=__ANY__ ;;
    *) if $2; then   # relative after a cd: refused in every phase if its name could be a work.md
         last=$(lower "${t##*/}" | sed -E 's/\{[^}]*\}/*/g')
         # shellcheck disable=SC2254,SC2194  # $last is a pattern on purpose
         case work.md in $last) t=__WORKMD_CD__ ;; *) t=__ANY_CD__ ;; esac
       fi ;;
  esac
  printf '%s%s\n' "$t" "$k"
}
# is_rev WORD -> 0 if git checkout reads WORD as a branch or commit: no file or folder has that name, and it
# names a commit or a branch on a remote (git checkout <branch> creates it from origin/<branch>). A glob or a
# name we can't read is never one: for-each-ref would read it as a pattern (* matches every remote branch).
is_rev() {
  case "$1" in *[*?[]* | *_Q_*) return 1 ;; esac
  [ ! -e "$ROOT/$1" ] && [ ! -e "$1" ] || return 1
  git -C "$ROOT" rev-parse --verify -q "$1^{commit}" >/dev/null 2>&1 && return 0
  [ -n "$(git -C "$ROOT" for-each-ref --format=x "refs/remotes/*/$1" 2>/dev/null)" ]
}
# may_be_folder SOURCE AFTER_CD -> 0 unless SOURCE is surely a file (an existing one, not a folder; a relative
# one after a cd could be anywhere)
may_be_folder() {
  case "$1" in */ | */. | . | .. | */.. | *_Q_* | *[*?[]*) return 0 ;; esac
  case "$1" in /*) ;; *) $2 && return 0 ;; esac
  [ -d "$1" ] || [ ! -f "$1" ]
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
      cp | mv | install | ln)
        # The destination is -t's value, else the last operand; the other operands are sources (an option's
        # value read as a source only adds a target). Into a folder (an existing one, one ending in /, -t's,
        # or with several sources; not with -T) the shell writes <folder>/<name of each source>; a source
        # ending in / or /., ., a glob or a name we can't read copies contents, so the folder itself is a
        # target too. mv removes its sources: they're targets as well. A place that a folder (mv, ln, cp -R)
        # may land on is marked n: there it can't be a work item's folder, docs/work or docs/work/<x>.
        dest=""; tdir=false; notdir=false; skip=false; dd=false; srcs=""; n=0; folders=false
        case "$verb" in mv | ln) folders=true ;; esac
        for a in "$@"; do
          if $skip; then skip=false; dest=$a; tdir=true; continue; fi
          if ! $dd; then
            case "$a" in
              --recursive | --archive | -[rRa]* | -[!-]*[rRa]*) [ "$verb" = cp ] && folders=true ;;
            esac
            case "$a" in
              --) dd=true; continue ;;
              -t | --target-directory) skip=true; continue ;;
              --target-directory=*) dest=${a#*=}; tdir=true; continue ;;
              -T | --no-target-directory) notdir=true; continue ;;
              --*) continue ;;
              -t?*) dest=${a#-t}; tdir=true; continue ;;
              -[!-]*t) skip=true; continue ;;
              -[!-]*T*) notdir=true; continue ;;
              -?*) continue ;;
            esac
          fi
          srcs+="$a"$'\n'; n=$((n + 1))
        done
        if ! $tdir; then
          # shellcheck disable=SC2106  # continue moves on to the next command part (the | while loop above)
          [ "$n" -gt 0 ] || continue
          dest=$(printf '%s' "$srcs" | tail -n 1); srcs=$(printf '%s' "$srcs" | sed '$d'); n=$((n - 1))
          [ -n "$srcs" ] && srcs+=$'\n'
        fi
        # shellcheck disable=SC2106  # continue moves on to the next command part (the | while loop above)
        [ -n "$dest" ] || continue
        into=false; at=false; dx=$dest   # dx: where it is, with ~ and $HOME worked out, for the -d test
        if $HOME_OK; then
          case "$dest" in
            '~' | '$HOME' | '${HOME}') dx=$HOME ;;
            # shellcheck disable=SC2088  # matching the literal words ~/ and $HOME/ that the command carries
            '~/'* | '$HOME/'* | '${HOME}/'*) dx="${HOME%/}/${dest#*/}" ;;
          esac
        fi
        case "$dest" in
          "'_Q_'" | '"_Q_"') ;;
          */) $notdir || into=true
              # into only because of the /: a folder that doesn't exist yet becomes the destination itself
              $tdir || [ "$n" -ne 1 ] || [ -d "$dx" ] || at=true ;;
          *) if ! $notdir && { $tdir || [ "$n" -gt 1 ] || [ -d "$dx" ]; }; then into=true; fi ;;
        esac
        while IFS= read -r s; do
          [ -n "$s" ] || continue
          [ "$verb" = mv ] && echo "$s"
          nk=""; $folders && may_be_folder "$s" "$after_cd" && nk=$'\tn'
          if ! $into; then echo "$dest$nk"; continue; fi
          $at && echo "${dest%/}$nk"
          case "$s" in */ | */. | . | "'_Q_'" | '"_Q_"' | *[*?[]*) echo "$dest$nk" ;; esac
          case "$s" in "'_Q_'" | '"_Q_"') continue ;; esac
          b=${s%/}; b=${b##*/}; [ -n "$b" ] && echo "${dest%/}/$b$nk"
        done <<<"$srcs"
        $into || [ -n "$srcs" ] || echo "$dest" ;;
      patch) echo "__ANY__" ;;
      git)
        case "${1:-}" in
          apply | am) echo "__ANY__" ;;
          stash) case "${2:-}" in pop | apply) echo "__ANY__" ;; esac ;;
          checkout | restore)
            # After --, every operand is a path; before it, only checkout's first operand can be a branch
            # or commit (then it's the source). Paths are judged whether or not they exist; a pattern (a
            # glob, quoted text, :/ magic) as the repository folder. The source decides whether a folder's
            # work.md files would change. git restore --staged (-S) without --worktree (-W) only changes
            # the index: no file is written; with both and no source, it restores from HEAD. Git takes a
            # unique prefix of a long option (--so, --st, --w).
            sub=$1; shift; dd=false; skipv=""; first=true; src=""; paths=""; staged=false; wtree=false
            for a in "$@"; do
              if [ -n "$skipv" ]; then [ "$skipv" = s ] && src=$a; skipv=""; continue; fi
              if ! $dd; then
                case "$a" in
                  --) dd=true; continue ;;
                  --so*=*) src=${a#*=}; continue ;;
                  -s | --so*) skipv=s; continue ;;
                  -b | -B | --orphan) skipv=b; continue ;;
                  --st*) staged=true; continue ;;
                  --w*) wtree=true; continue ;;
                  -[!-]*)   # short options, maybe combined (-SW); -s takes the rest as its value
                    o=${a#-}; o=${o%%s*}
                    case "$o" in *S*) staged=true ;; esac
                    case "$o" in *W*) wtree=true ;; esac
                    case "${a#-}" in "$o"s) skipv=s ;; "$o"s?*) src=${a#-"$o"s} ;; esac
                    continue ;;
                  -*) continue ;;
                esac
                if $first && [ "$sub" = checkout ]; then
                  first=false
                  if is_rev "$a"; then src=$a; continue; fi
                fi
              fi
              first=false
              case "$a" in
                "'_Q_'" | '"_Q_"' | :*) a=$ROOT ;;
                /*[*?[]*) a=$ROOT ;;
                *[*?[]*) $after_cd || a=$ROOT ;;
              esac
              paths+="$a"$'\n'
            done
            if [ "$sub" = restore ] && $staged; then
              if $wtree; then src=${src:-HEAD}; else paths=""; fi
            fi
            printf '%s' "$paths" | while IFS= read -r a; do printf '%s\tg:%s\n' "$a" "$src"; done ;;
        esac ;;
    esac
    } | while IFS= read -r t; do
      case "$t" in *$'\t'*) emit "${t%%$'\t'*}" "$after_cd" "${t#*$'\t'}" ;; *) emit "$t" "$after_cd" ;; esac
    done
  done | grep -vE '^(/dev/|&|$)' | sort -u
}
targets=$(list_targets)
$ANY_BYTE && targets+=$'\n__ANY__'
[ -n "$targets" ] || exit 0
root_phys

reasons=""
add() { reasons+="$1"$'\n'; }
# Caches, so that judging many paths (a brace list's words) stays cheap. PD: where each folder really is.
# For paths primed by prime_paths (one git call and one grep per path rule for all of them): which ones git
# ignores, and which rules each matches. edit_allowed's answer depends on the path only through the rules
# it matches (always-editable paths, the tiers' path rules), so paths that match the same ones share it.
PD_CACHE=$'\n'; IGN_PRIMED=$'\n'; IGN_YES=$'\n'; EA_KEYS=$'\n'; EA_K=(); EA_R=(); EA_W=()
physdir_c() {   # physdir_c FOLDER -> REPLY: _physdir FOLDER, cached
  local v
  case "$PD_CACHE" in *$'\n'"$1"$'\001'*) v=${PD_CACHE#*$'\n'"$1"$'\001'}; REPLY=${v%%$'\n'*}; return ;; esac
  REPLY=$(_physdir "$1"); PD_CACHE+="$1"$'\001'"$REPLY"$'\n'
}
paths_of() {   # paths_of ABS -> PATHS: physpath ABS, without a subshell unless ABS is a symlink or ends in . or ..
  local base=${1##*/} parent=${1%/*} p
  case "$base" in "" | . | ..) PATHS=$(physpath "$1"); return ;; esac
  physdir_c "${parent:-/}"; p="${REPLY%/}/$base"
  if [ -L "$p" ]; then PATHS=$(physpath "$1"); else PATHS=$p; fi
}
prime_paths() {   # prime_paths RELS (one per line, normalised)
  local rels=$1 x rule m bits rel
  [ -n "$rels" ] || return 0
  # git check-ignore exits 1 when nothing is ignored; anything else leaves the paths unprimed
  if x=$(while IFS= read -r rel; do printf '%s\0%s/\0' "$rel" "$rel"; done <<<"$rels" |
         git -C "$ROOT" check-ignore -z --stdin 2>/dev/null | tr '\0' '\n'; exit "${PIPESTATUS[1]}") || [ $? -eq 1 ]; then
    IGN_PRIMED+=$rels$'\n'
    while IFS= read -r rel; do [ -n "$rel" ] && IGN_YES+="${rel%/}"$'\n'; done <<<"$x"
  fi
  bits=()
  while IFS= read -r rule; do
    m=$'\n'$(grep -E "$rule" <<<"$rels")$'\n'
    x=0; while IFS= read -r rel; do
      case "$m" in *$'\n'"$rel"$'\n'*) bits[x]="${bits[x]:-}1" ;; *) bits[x]="${bits[x]:-}0" ;; esac; x=$((x + 1))
    done <<<"$rels"
  done < <(printf '%s\n' "$EXEMPT_REGEX" "$DEFAULT_TEST_PATHS"
           cfg --arg ts "$TIERS" '($ts | split(" ")) as $t | (.process.path_rules // {}) | .[$t[]] // empty')
  x=0; while IFS= read -r rel; do EA_KEYS+="$rel"$'\001'"${bits[x]}"$'\n'; x=$((x + 1)); done <<<"$rels"
}
ignored() {   # ignored REL -> 0 if git ignores REL (or a folder of that name)
  case "$IGN_PRIMED" in *$'\n'"$1"$'\n'*)
    case "$IGN_YES" in *$'\n'"$1"$'\n'*) return 0 ;; *) return 1 ;; esac ;;
  esac
  git -C "$ROOT" check-ignore -- "$1" "$1/" >/dev/null 2>&1
}
allowed() {   # allowed REL -> EA_RC and EA_WHY: edit_allowed's answer, shared by paths with the same key
  local key="" v i=0
  case "$EA_KEYS" in *$'\n'"$1"$'\001'*) v=${EA_KEYS#*$'\n'"$1"$'\001'}; key=${v%%$'\n'*} ;; esac
  if [ -n "$key" ]; then
    while [ "$i" -lt "${#EA_K[@]}" ]; do
      if [ "${EA_K[i]}" = "$key" ]; then EA_RC=${EA_R[i]}; EA_WHY=${EA_W[i]}; return; fi
      i=$((i + 1))
    done
  fi
  EA_WHY=$(edit_allowed "$1"); EA_RC=$?
  if [ -n "$key" ]; then EA_K+=("$key"); EA_R+=("$EA_RC"); EA_W+=("$EA_WHY"); fi
}
# holds_items REL PHYS -> 0 if the folder holds work items' records (a work.md under docs/work)
holds_items() {
  local l w
  l=$(lower "$1")
  case "$l" in
    "" | docs | docs/work) for w in "$ROOT_PHYS"/docs/work/*/work.md; do [ -f "$w" ] && return 0; done; return 1 ;;
    docs/work/*/*) return 1 ;;
    docs/work/*) [ -f "$2/work.md" ] ;;
    *)   # another spelling the file system folds to docs, docs/work or an item (KELVIN SIGN for k on APFS)
      case "$l" in */*/*/*) return 1 ;; esac
      if [ "$2" -ef "$ROOT_PHYS/docs" ] || [ "$2" -ef "$ROOT_PHYS/docs/work" ]; then holds_items docs "$2"; return; fi
      [ "${2%/*}" -ef "$ROOT_PHYS/docs/work" ] && [ -f "$2/work.md" ] ;;
  esac
}
# workmd_fs PHYS REL -> 0 if PHYS is an existing work item's work.md under a spelling the file system folds
# to it (worK.md or docs/worK/… with K = KELVIN SIGN on APFS: is_workmd's letter case doesn't cover those)
workmd_fs() {
  case "$2" in */*/*/*/*) return 1 ;; */*/*/*) ;; *) return 1 ;; esac
  local d=${1%/*}
  [ -e "$1" ] && [ "$1" -ef "$d/work.md" ] && [ "${d%/*}" -ef "$ROOT_PHYS/docs/work" ]
}
# judge_folder PHYS REL KIND: a folder is judged by what it holds
judge_folder() {
  local p=$1 rel=$2 kind=$3 shown=${2:-the repository folder} src changed why
  if holds_items "$rel" "$p"; then
    case "$kind" in
      g:*)   # git checkout / restore: refused only if it would change a work.md (from a source, one that
             # differs from it in the worktree or the index; from the index, one that differs in the worktree)
        src=${kind#g:}
        case "$src" in
          -* | *_Q_*) changed="its work.md files (the guard can't read the source)" ;;
          *) if changed=$(git -C "$ROOT" diff --name-only ${src:+"$src"} -- "${rel:-.}" 2>/dev/null) &&
                { [ -z "$src" ] || changed+=$'\n'$(git -C "$ROOT" diff --cached --name-only "$src" -- "${rel:-.}" 2>/dev/null); }; then
               changed=$(grep -Ei '^docs/work/[^/]+/work\.md$' <<<"$changed" | sort -u | tr '\n' ' ' | sed 's/ $//')
             else
               changed="its work.md files (git couldn't compare it with the source)"
             fi ;;
        esac
        if [ -n "$changed" ]; then
          add "- $shown: restoring it would undo uncommitted changes to $changed (records only .oomm/oomm.sh writes): commit them first, or name the files you mean."
          return
        fi ;;
      *)
        add "- $shown: holds work items' records (work.md); this command would replace or remove them. Change an item's phase and approvals with .oomm/oomm.sh and its other files one by one with the file edit tool. No oomm.sh command removes a work item: ask the user to do it."
        return ;;
    esac
  fi
  if [ -z "$rel" ]; then
    why=$(edit_allowed "__any_code_file__") || add "- the repository folder itself counts as code:"$'\n'"$why"
    return
  fi
  git -C "$ROOT" check-ignore -q -- "$rel/" 2>/dev/null && return
  why=$(edit_allowed "$rel/__any_file__") || add "- $rel/ (a folder, so any file in it):"$'\n'"$why"
}
# judge ABS KIND: every place ABS really is (physpath): outside the repository allowed; a work.md refused;
# the repository folder or an existing folder judged by what it holds; git-ignored allowed; else edit_allowed
judge() {
  local p rel lr nw
  paths_of "$1"
  while IFS= read -r p; do
    if rel=$(in_root "$p"); then :
    elif contains_root "$p"; then rel=""
    else continue   # outside the repository: temp files, the home folder
    fi
    if [ "$2" = n ] && [ -n "$rel" ]; then
      lr=$(lower "$rel"); nw=false
      case "$lr" in
        docs/work/*/*) ;;
        docs/work | docs/work/*) nw=true ;;
        */*/*/*) ;;
        *)   # another spelling the file system folds to docs/work (KELVIN SIGN for k on APFS)
          { [ -e "$p" ] && [ "$p" -ef "$ROOT_PHYS/docs/work" ]; } || [ "${p%/*}" -ef "$ROOT_PHYS/docs/work" ] && nw=true ;;
      esac
      if $nw; then
        add "- $rel: a folder copied or moved here would create or replace a work item (its work.md). Create work items with .oomm/oomm.sh new; no oomm.sh command replaces or removes one: ask the user to do it."
        continue
      fi
    fi
    if [ -n "$rel" ] && { is_workmd "$rel" || workmd_fs "$p" "$rel"; }; then
      add "- $rel: change a work item's phase and approvals with .oomm/oomm.sh, and its other parts with the file edit tool, not the shell."
      continue
    fi
    if [ -z "$rel" ] || { [ -d "$p" ] && [ ! -L "$p" ]; }; then judge_folder "$p" "$rel" "$2"; continue; fi
    ignored "$rel" && continue
    allowed "$rel"; [ "$EA_RC" = 0 ] || add "- $rel:"$'\n'"$EA_WHY"
  done <<<"$PATHS"
}
# expand_braces WORD MAX -> the words brace expansion makes of WORD's comma lists ({a,b}; nested ones from
# the inside out), one per line; fails if that would be more than MAX words. Other braces ({x..y}, ${…}) stay
# as written. Depth first, so a list too big fails after at most MAX+1 finished words.
expand_braces() {
  local list=$1$'\n' out="" w pre body post new n=0 re='^(.*)\{([^{}]*,[^{}]*)\}(.*)$'
  while [ -n "$list" ]; do
    w=${list%%$'\n'*}; list=${list#*$'\n'}
    if [[ $w =~ $re ]] && [ "${BASH_REMATCH[1]: -1}" != '$' ]; then
      pre=${BASH_REMATCH[1]}; body=${BASH_REMATCH[2]},; post=${BASH_REMATCH[3]}; new=""
      while [ -n "$body" ]; do new+="$pre${body%%,*}$post"$'\n'; body=${body#*,}; done
      list=$new$list
    else
      out+="$w"$'\n'; n=$((n + 1))
      [ "$n" -le "$2" ] || return 1
    fi
  done
  printf '%s' "$out"
}
# judge_glob ABS KIND: a glob is also judged by the existing paths it matches (any letter case). Comma lists
# in braces are expanded first, and each word judged as written and as a glob; other braces are read as *
# (a list holding ${…} as a whole, and next to another brace or a * as one *, not zsh's **). The lists of one
# command expand to at most 64 words together (BRACE_LEFT), so its cost is bounded; a list not expanded
# (past that budget) is judged as written and with each list read as * (glob_matches).
BRACE_LEFT=64
judge_glob() {
  local alts a rels="" p rel
  if [ "$BRACE_LEFT" -gt 0 ] && alts=$(expand_braces "$1" "$BRACE_LEFT") && [ "$alts" != "$1"$'\n' ]; then
    while IFS= read -r a; do   # prime the caches with the words' paths, then judge each word
      BRACE_LEFT=$((BRACE_LEFT - 1))
      paths_of "$a"
      while IFS= read -r p; do
        rel=$(in_root "$p") && [ -n "$rel" ] || continue
        case "/$rel/" in *//* | */./* | */../*) ;; *) rels+=$rel$'\n' ;; esac
      done <<<"$PATHS"
    done <<<"$alts"
    prime_paths "${rels%$'\n'}"
    while IFS= read -r a; do
      judge "$a" "$2"
      # shellcheck disable=SC1083  # { is a bracket member here: a brace list marks a glob word
      case "$a" in *[*?[{]*) glob_matches "$a" "$2" ;; esac
    done <<<"$alts"
    return
  fi
  glob_matches "$1" "$2"
}
# glob_matches ABS KIND: each match gets cheap checks only (a work.md name, a folder that may hold work items
# or contain the repository, a symlink after the literal part); one that hits is judged in full. With **
# (any depth in zsh) the literal folder before it is judged as a folder target.
glob_matches() {
  local pat lit rest m b q r hit
  local m1=$'\001'
  case "$1" in
    *[{}]*) pat=$(printf '%s' "$1" | sed -E "s/\\\$\\{[^}]*\\}/$m1/g; s/\\{[^}]*\\}/$m1/g; s/$m1+/$m1/g; s/\\*$m1/*/g; s/$m1\\*/*/g; s/$m1/*/g") ;;
    *) pat=$1 ;;
  esac
  # a brace list not expanded (past the budget, too many words, or not a list) is judged as * as well: the
  # word as written may match a rule (tests/) that the words it stands for don't
  [ "$pat" = "$1" ] || judge "$pat" "$2"
  lit=${pat%%[*?[]*}; lit=${lit%/*}; rest=${pat#"$lit"/}
  case "$rest" in *'**'*) judge "${lit:-/}" "$2" ;; esac
  glob_list "$lit" "$rest"
  for m in ${MATCHES[@]+"${MATCHES[@]}"}; do
    hit=false; b=${m##*/}
    case "$b" in [wW][oO][rR][kK].[mM][dD]) hit=true ;; esac
    if ! $hit && [ -d "$m" ]; then
      case "$m" in *[dD][oO][cC][sS] | *[dD][oO][cC][sS]/[wW][oO][rR][kK] | *[dD][oO][cC][sS]/[wW][oO][rR][kK]/*) hit=true ;; esac
      $hit || ! contains_root "$m" || hit=true
    fi
    if ! $hit; then
      r=${m#"$lit"/}; q=$lit
      while [ -n "$r" ]; do
        q="$q/${r%%/*}"; [ -L "$q" ] && { hit=true; break; }
        case "$r" in */*) r=${r#*/} ;; *) r="" ;; esac
      done
    fi
    if $hit; then judge "$m" "$2"; fi
  done
}
# glob_list LIT REST -> MATCHES: the paths LIT/REST matches (REST a glob, any letter case), in this shell
glob_list() {
  local IFS='' ng=false nc=false
  shopt -q nullglob && ng=true; shopt -q nocaseglob && nc=true
  shopt -s nullglob nocaseglob
  # shellcheck disable=SC2206  # $2 is the glob, on purpose
  MATCHES=("$1"/$2)
  $ng || shopt -u nullglob; $nc || shopt -u nocaseglob
}

while IFS= read -r line; do
  t=${line%%$'\t'*}; kind=""
  case "$line" in *$'\t'*) kind=${line#*$'\t'} ;; esac
  case "$t" in "" | "''" | '""' | "'_Q_'" | '"_Q_"') continue ;; esac
  if [ "$t" = "__ANY__" ]; then
    why=$(edit_allowed "__any_code_file__") || add "- this command can change code:"$'\n'"$why"
    continue
  fi
  if [ "$t" = "__WORKMD_CD__" ]; then
    add "- a name that could be a work.md, after a cd: change a work item's phase and approvals with .oomm/oomm.sh, and its other parts with the file edit tool, not the shell (if it isn't a work item's, write it as an absolute path)."
    continue
  fi
  if [ "$t" = "__ANY_CD__" ]; then
    why=$(edit_allowed "__any_code_file__") || add "- a relative path after a cd: the guard can't tell which file it names, so it counts as code. Write it as an absolute path ($ROOT/…); that is not a work-around:"$'\n'"$why"
    continue
  fi
  case "$t" in /*) abs=$t ;; *) abs="$PWD/$t" ;; esac
  judge "$abs" "$kind"
  case "$t" in *[*?[]* | {*,*}* | *[!$]{*,*}* | {*..*}* | *[!$]{*..*}*) judge_glob "$abs" "$kind" ;; esac
done <<<"$targets"

[ -z "$reasons" ] && exit 0
block "Blocked: this shell command changes files the Oomm process doesn't allow yet on branch '$(current_branch)'.
$reasons
Don't work around this with another command or tool; finish the missing step first, or ask the user."
