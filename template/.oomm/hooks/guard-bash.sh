#!/usr/bin/env bash
# PreToolUse hook (Bash). Closes the gap where files are changed through the shell instead of the
# Edit and Write tools. It recognises the common forms (redirection into a file, including >|, >!, >>|
# and >&file; sed -i / perl -i; tee, cp, mv (its sources too), ln (a hard link's sources too), rm, touch,
# truncate; git rm/mv/clean/reset --hard/checkout/restore, git stash push (by the files it rewrites) and
# pop and apply, after git's global options; patch, git apply and git am, by the paths in the patch; find
# -delete, -exec/-execdir/-ok and -fprint, by the files it matches; GNU time -o), spelled as the shell
# reads them (\rm, /bin/rm, s''ed), after wrappers and their options (sudo -u x, nohup, nice -n 5, timeout
# 5, env -i, stdbuf, xargs, which runs its command on input the guard can't know), inside $( ), backticks
# and <( ) quoted or not, and inside the readable command string of bash/sh -c and a heredoc fed to a
# shell. It applies the same rule as guard-edit.sh to each target, judged where the shell will really
# write it: ~ is the home folder, symlinks and other spellings of the repository are resolved, a cp/mv
# into a folder writes <folder>/<name>, a glob (zsh's groups, ^, #, ~ and <n-m> too) is also judged by
# the files it matches, and a folder by what it holds (one holding work items' records is refused, the
# repository folder counts as code). Values it can work out are used ($TMPDIR, $(mktemp), $PWD, $(pwd),
# a variable set once in the command, a for loop over plain words); any other name made when the command
# runs is judged by its last part: one that could be a work.md, or a folder holding work items, is
# refused, the rest counts as code (an absolute folder outside the repository before it is allowed).
# Git-ignored files that aren't tracked (build output, node_modules) and temporary files are always
# allowed. Programs, scripts and interpreters it doesn't parse (a pipe into sh, bash script.sh) are
# allowed: it's a guard rail, not a sandbox; AGENTS.md forbids working around it. A few shapes that hide
# a cd or a write from the parser itself are refused in every phase, each with a message saying what to
# write instead: eval, a command name made when the command runs ($EDITOR, $(…)d), a shell -c string it
# can't read ("$CMD", $'…' with escapes, more than three nested shells), a write through a link the same
# command makes, a patch it can't read (from a pipe), a zsh group it can't read, a raw \001 byte, and
# .. or / inside a brace list past its budget.
set -uo pipefail
# shellcheck source=../lib.sh
. "$(dirname "$0")/../lib.sh"

command -v jq >/dev/null || exit 0
input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
[ -n "$cmd" ] || exit 0
git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1 || exit 0
# A \001 byte is the parser's record separator below: a command holding one could hide a target. A \002 byte
# (MK) starts every mark the guard makes for itself (MK__ANY__, ${MK__CS1__}, MK__SH1__: docs/work/
# 2026-12-12-guard-runtime), so no text a command holds can look like one.
MK=$'\002'
# Fail closed: a command too big to judge quickly, or a parsing step (awk, sed) that fails, is refused, so a
# step that dies can't leave the parse empty and let the command through.
[ "${#cmd}" -le 65536 ] || block "Blocked: this command is over 64 KiB, too big for the guard to check. Split it into smaller commands, or write a long file with the edit tool."
pfail() { block "Blocked: the guard couldn't parse this command (its $1 step failed), so it can't be checked. Split it into smaller commands."; }
case "$cmd" in *$'\001'* | *"$MK"*)
  block "Blocked: this command holds a raw control byte (\001 or \002) that the guard uses for itself, so it can't be checked. Write it as an escape (printf '\001', printf '\002') instead." ;;
esac

# Awk functions shared by the passes below (their text is spliced into each awk program).
# close_of(s, i): the index of the ) matching the ( at i (past the end if none); quoted text and escaped
# characters do not count. arith_at(s, i): $(( at i is arithmetic when the ( after $( closes right before the )
# that closes $( (bash and zsh); else it is $( around a subshell: $((echo hi) ).
# shellcheck disable=SC2016  # awk code, not shell
CLOSE_AWK='
  function close_of(s, i,   n, k, dp, c, q, e) {
    n = length(s); dp = 0; q = ""
    for (k = i; k <= n; k++) {
      c = substr(s, k, 1)
      if (q == "\047") { if (c == "\047") q = ""; continue }
      if (c == "\\") { k++; continue }
      if (q == "\"") {
        if (c == "\"") q = ""
        else if (c == "$" && substr(s, k + 1, 1) == "(") k = close_of(s, k + 1)
        else if (c == "\140") { e = index(substr(s, k + 1), "\140"); if (e) k += e }   # \140: a backtick
        continue
      }
      if (c == "\047" || c == "\"") { q = c; continue }
      if (c == "(") dp++
      else if (c == ")") { dp--; if (dp == 0) return k }
    }
    return n + 1
  }
  function arith_at(s, i,   k) { k = close_of(s, i + 1); return k <= length(s) && close_of(s, i + 2) == k - 1 }'
# wrap(n, d): wrappers that run the command after them, with their options (docs/work/2026-12-12-guard-runtime):
# 1 if the word n (quotes and backslashes removed) is a wrapper (also by path: /usr/bin/env), one of its options
# or an option's value (short, or long like --user root), so the command name comes later; 0 if n is the
# command name. State per context d: WP (the wrapper; "-" after command -v, which runs nothing), WV (an
# option's value comes next), TD (timeout's duration read), XR (xargs' replace string, XQ: it comes next). The
# caller resets them at each new command.
# shellcheck disable=SC2016  # awk code, not shell
WRAP_AWK='
  # vl(p): the short options of wrapper p that take a value
  function vl(p) {
    if (p == "nice") return "n"
    if (p ~ /timeout$/) return "ks"
    if (p == "stdbuf") return "ioe"
    if (p == "sudo") return "ughpCrtUTDR"
    if (p == "doas") return "uC"
    if (p == "env") return "uPCS"
    if (p == "exec") return "a"
    if (p == "time") return "of"
    return ""
  }
  function wrap(n, d,   p, b, i, L) {
    if (WV[d]) { WV[d] = 0; if (XQ[d]) { XR[d] = n; XQ[d] = 0 }; return 1 }
    p = WP[d]
    if (p == "-") return 1
    if (p != "" && p != "nohup" && p != "builtin" && n ~ /^-/) {
      if (n == "--") return 1
      if (n ~ /^--(user|group|signal|kill-after|adjustment|input|output|error|unset|chdir|chroot|split-string|format|max-args|max-procs|max-chars|delimiter|arg-file)$/) { WV[d] = 1; return 1 }
      # a bundle (-iu X, -nu root, -vs KILL): the first letter that takes a value takes the rest of the word,
      # or the next word when it is last
      L = vl(p)
      if (L != "" && n ~ /^-[A-Za-z0-9]+$/) {
        for (i = 2; i <= length(n); i++) if (index(L, substr(n, i, 1))) { if (i == length(n)) WV[d] = 1; break }
      }
      else if (p == "command" && n ~ /^-[A-Za-z]*[vV]/) WP[d] = "-"
      else if (p == "xargs") {
        if (n ~ /^-[nLPsdEaI]$/) { WV[d] = 1; if (n == "-I") XQ[d] = 1 }
        else if (n ~ /^-I./) XR[d] = substr(n, 3)
        else if (n ~ /^-i/) XR[d] = (length(n) > 2) ? substr(n, 3) : "{}"
        else if (n ~ /^--replace/) XR[d] = index(n, "=") ? substr(n, index(n, "=") + 1) : "{}"
      }
      return 1
    }
    if (p ~ /timeout$/ && !TD[d]) { TD[d] = 1; return 1 }
    b = n; sub(/.*\//, "", b)   # by path too: /usr/bin/env, /usr/bin/nohup (command, builtin and exec are builtins)
    if (b ~ /^(sudo|doas|nohup|nice|timeout|gtimeout|stdbuf|env|command|builtin|exec|time|xargs)$/ && (b == n || b !~ /^(command|builtin|exec)$/)) { WP[d] = b; TD[d] = 0; return 1 }
    return 0
  }'

# The heredocs and the shell strings (docs/work/2026-12-12-guard-runtime): one walk over the command that
# tracks quotes, comments, $( ), backticks and arithmetic. A << outside quotes, comments and arithmetic, and
# not part of <<<, starts a heredoc; its body runs from the next line to its delimiter line (tabs stripped
# first with <<-). Mode "drop" removes the bodies (raw: the command with its quotes, read for command names
# and targets below); mode "bodies" prints them (patches fed to git apply or patch). With sh=1, the command
# string of a shell's -c (bash, sh, zsh, dash, ksh, after wrappers, xargs or find -exec), of env -S or of trap
# (its first operand, not - or -p), and
# the body of a heredoc fed to a shell with no script operand (env -S'…' and --split-string=… too), is appended
# to the command after a line __SPL<n>__ and read like the rest; its word becomes __SH<n>__ (a heredoc's: a
# line of its own after the << line), so VAR_AWK knows where it stands. Positional parameters in it are
# run-time names, and so is
# the {} of xargs -I or find -exec (${__IN__}). A string the guard can't read (an expansion it can't work
# out, $'…' with escapes, a substitution) or shells nested more than three deep: the shell's name is printed
# on the first line, to be refused. Each appended string starts afresh: what is open before it is closed.
# shellcheck disable=SC2016  # awk code, not shell
PREP_AWK=$CLOSE_AWK$WRAP_AWK'
  function reset(dd) { CX[dd] = 1; WP[dd] = ""; WV[dd] = 0; TD[dd] = 0; XQ[dd] = 0; XR[dd] = ""; XA[dd] = 0; SH[dd] = 0; SN[dd] = ""; FX[dd] = 0; RD[dd] = 0; OV[dd] = 0; WA[dd] = 0 }
  function push(t) { d++; T[d] = t; Q[d] = ""; PD[d] = 0; reset(d) }
  function app(x) { out = out x }
  function ws() { if (!WA[d] && T[d] != "((" && T[d] != "$[") { WA[d] = 1; WSO[d] = length(out) + 1 } }
  # the word as the shell reads it, for names and options: quotes and backslashes removed
  function unq(w,   i, c, q, o, m) {
    o = ""; q = ""; m = length(w)
    for (i = 1; i <= m; i++) {
      c = substr(w, i, 1)
      if (q == "") { if (c == "\\") { o = o substr(w, ++i, 1); continue }; if (c == "\047" || c == "\"") { q = c; continue }; o = o c }
      else if (c == q) q = ""
      else if (q == "\"" && c == "\\") o = o substr(w, ++i, 1)
      else o = o c
    }
    return o
  }
  function okname(nm) { return nm ~ /^(HOME|TMPDIR|PWD|RANDOM|SECONDS|EPOCHSECONDS|EPOCHREALTIME|BASHPID|PPID|UID|EUID|LINENO)$/ || (nm in ASG) }
  # dollar(w, i): the expansion at w[i] (a $): 1 if the guard works it out; XE: the index of its last character
  function dollar(w, i,   c, e, nm, k, t) {
    c = substr(w, i + 1, 1)
    if (c == "{") {
      e = index(substr(w, i + 2), "}"); if (!e) { XE = length(w); return 0 }
      XE = i + 1 + e; nm = substr(w, i + 2, e - 1)
      if (nm ~ /^#[A-Za-z_][A-Za-z0-9_]*$/) return 1
      return nm ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && okname(nm)
    }
    if (c == "(") {
      k = close_of(w, i + 1); XE = k
      t = substr(w, i + 2, k - i - 2)
      if (substr(w, i + 2, 1) == "(" && arith_at(w, i)) return !index(substr(t, 2), "$(") && !index(t, "\140")
      gsub(/^[ \t]+|[ \t]+$/, "", t)
      return t ~ /^(pwd|pwd -P|pwd -L|git rev-parse --show-toplevel)$/
    }
    if (c == "[") { e = index(substr(w, i + 2), "]"); XE = e ? i + 1 + e : length(w); return !index(substr(w, i, XE - i + 1), "$(") }
    if (c ~ /[A-Za-z_]/) { k = i + 1; while (k <= length(w) && substr(w, k, 1) ~ /[A-Za-z0-9_]/) k++; XE = k - 1; return okname(substr(w, i + 1, k - i - 1)) }
    if (c ~ /[$!?#-]/) { XE = i + 1; return 1 }
    if (c ~ /[0-9@*]/) { XE = i + 1; return 0 }
    XE = i; return 1
  }
  # decode(w, hd): the text a shell gets from the word w (hd: a heredoc body, where " is text) -> DEC; DOK: 0
  # if it holds what the guard can not work out
  function decode(w, hd,   i, c, q, o, m, e) {
    o = ""; q = hd ? "H" : ""; m = length(w); DOK = 1; DCH = 0
    for (i = 1; i <= m; i++) {
      c = substr(w, i, 1)
      if (q == "\047") { if (c == "\047") q = ""; else { o = o c; if (c == "$") DCH = 1 }; continue }
      if (q == "A") { if (c == "\\") DOK = 0; if (c == "\047") q = ""; else { o = o c; if (c == "$") DCH = 1 }; continue }
      if (c == "\\") {
        e = substr(w, i + 1, 1); i++
        if (e == "$") DCH = 1
        if (q == "") { if (e != "\n") o = o e; continue }
        if (e == "\n") continue
        if (e == "$" || e == "\140" || e == "\\" || (e == "\"" && q == "\"")) { o = o e; continue }
        o = o "\\" e; continue
      }
      if (c == "$" && q == "" && substr(w, i + 1, 1) == "\047") { q = "A"; i++; continue }
      if (c == "$" && q == "" && substr(w, i + 1, 1) == "\"") { q = "\""; i++; continue }
      if (c == "$") { if (!dollar(w, i)) DOK = 0; o = o substr(w, i, XE - i + 1); i = XE; continue }
      if (c == "\140") { DOK = 0; o = o c; continue }
      if (q == "" && (c == "\047" || c == "\"")) { q = c; continue }
      if (q == "\"" && c == "\"") { q = ""; continue }
      o = o c
    }
    DEC = o
  }
  function addlines(t,   m, x) { m = split(t, A, "\n"); for (x = 1; x <= m; x++) { NL++; L[NL] = A[x]; LO[NL] = LO[NL - 1] + length(L[NL - 1]) + 1 } }
  function lineof(p,   lo, hi, mid) { lo = 1; hi = NL; while (lo < hi) { mid = int((lo + hi + 1) / 2); if (LO[mid] <= p) lo = mid; else hi = mid - 1 }; return lo }
  # splice(w, dd, hd, quoted): append the text of a shell string (or of a heredoc fed to a shell)
  function splice(w, dd, hd, quoted,   t, dep, r, k) {
    dep = CDEP[CUR] + 1
    if (hd && quoted) { DEC = w; DOK = 1; DCH = index(w, "$") > 0 } else decode(w, hd)
    SHTOK = "\002__SH__"
    if (!DOK || dep > 3) { BAD = BAD "\t" (SN[dd] != "" ? SN[dd] : "sh"); return }
    t = DEC
    if (XA[dd] || FX[dd]) { r = ""; while ((k = index(t, "{}")) > 0) { r = r substr(t, 1, k - 1) "${\002__IN__}"; t = substr(t, k + 2) }; t = r t }
    if (XR[dd] != "" && XR[dd] != "{}") { r = ""; while ((k = index(t, XR[dd])) > 0) { r = r substr(t, 1, k - 1) "${\002__IN__}"; t = substr(t, k + length(XR[dd])) }; t = r t }
    NCH++; CDEP[NCH] = dep; CSEP[NCH] = n + 1; CSL[NCH] = NL + 1; SHTOK = "\002__SH" NCH "__"
    # a $ the child shell expands itself (in single quotes, $'…', \$, a quoted heredoc): the string runs in a
    # child shell that sees only exported variables, so values set before it are not known there (CHILD in
    # VAR_AWK); not for a trap action, which runs in this shell
    CHL[NCH] = DCH && SN[dd] != "trap"
    s = s "\n" t; n = length(s); addlines(t)
  }
  # finish(dd): the word that ends here, for the command state of context dd
  function finish(dd,   w, n0, b) {
    if (!WA[dd]) return
    WA[dd] = 0; w = substr(out, WSO[dd])
    if (RD[dd]) { RD[dd] = 0; return }
    if (w ~ /^[0-9]*[<>]/ || w ~ /^&>/) { if (w ~ /^([0-9]*(<<<|<>|<&|<|>>|>&|>\||>)|&>>?)$/) RD[dd] = 1; return }
    if (SH[dd] == 2 && unq(w) == "--") return
    if (SH[dd] == 2) { SH[dd] = 3; if (sh) { splice(w, dd, 0, 0); out = substr(out, 1, WSO[dd] - 1) SHTOK }; return }
    n0 = unq(w)
    if (SH[dd] == 4) {   # trap: its first operand is a shell string (not -, -p, -l)
      if (n0 == "--") return
      SH[dd] = 3
      if (n0 != "-" && n0 !~ /^-[lp]+$/ && sh) { splice(w, dd, 0, 0); out = substr(out, 1, WSO[dd] - 1) SHTOK }
      return
    }
    if (SH[dd] == 1) {
      if (OV[dd]) { OV[dd] = 0; return }
      if (n0 ~ /^([-+][oO]|--rcfile|--init-file|--emulate)$/) { OV[dd] = 1; return }
      if (n0 ~ /^-[A-Za-z]*c[A-Za-z]*$/) { SH[dd] = 2; return }
      if (n0 !~ /^[-+]/) SH[dd] = 3
      return
    }
    if (!CX[dd]) { if (FX[dd] && n0 ~ /^-(exec|execdir|ok|okdir)$/) CX[dd] = 1; return }
    if (w ~ /^[A-Za-z_][A-Za-z0-9_]*\+?=/) { if (w ~ /^[A-Za-z_][A-Za-z0-9_]*=[A-Za-z0-9_.\/@:+,-]*$/) { b = w; sub(/=.*/, "", b); ASG[b] = 1 }; return }
    if (n0 ~ /^(if|then|else|elif|fi|do|done|while|until|for|in|case|esac|select|function|\{|\}|!|\[\[|\]\])$/) return
    if (WP[dd] == "env" && !WV[dd] && (n0 ~ /^-[0iv]*S$/ || n0 == "--split-string")) { SH[dd] = 2; SN[dd] = "env -S"; return }
    if (WP[dd] == "env" && !WV[dd] && (n0 ~ /^-[0iv]*S./ || n0 ~ /^--split-string=/)) {   # env -S'…', -iS'…', --split-string=…
      SN[dd] = "env -S"; SH[dd] = 3; b = (n0 ~ /^-[0iv]*S/) ? index(w, "S") + 1 : index(w, "=") + 1
      if (sh) { splice(substr(w, b), dd, 0, 0); out = substr(out, 1, WSO[dd] - 1) SHTOK }
      return
    }
    if (wrap(n0, dd)) { if (WP[dd] == "xargs") XA[dd] = 1; return }
    b = n0; sub(/.*\//, "", b)
    CX[dd] = 0
    if (b ~ /^(bash|sh|zsh|dash|ksh)$/) { SH[dd] = 1; SN[dd] = b }
    else if (n0 == "trap") { SH[dd] = 4; SN[dd] = "trap" }
    else if (b == "find") FX[dd] = 1
  }
  function closeall(   dd) {
    for (dd = d; dd >= 0; dd--) {
      if (Q[dd] == "\"") app("\""); else if (Q[dd] == "\047" || Q[dd] == "A") app("\047"); else finish(dd)
      if (dd > 0) app(T[dd] == "\140" ? "\140" : T[dd] == "$[" ? "]" : T[dd] == "((" ? "))" : ")")
    }
    d = 0; T[0] = ""; Q[0] = ""; reset(0); HN = 0
  }
  # a newline outside quotes: the bodies of the heredocs started on its line
  function bodies(   k, h, x, lim, body, nb) {
    k = lineof(i) + 1; lim = (CUR < NCH) ? CSL[CUR + 1] : NL + 1
    for (h = 1; h <= HN; h++) {
      body = ""; nb = 0
      while (k < lim) {
        x = L[k]; if (HS[h]) sub(/^\t+/, "", x)
        if (x == HD[h]) break
        if (mode == "bodies") print x
        body = body (nb++ ? "\n" : "") x; k++
      }
      if (HSH[h] && sh) { splice(body, HDD[h], 1, HQ[h]); if (SHTOK != "\002__SH__") app(SHTOK "\n") }
      if (k < lim) k++
    }
    HN = 0
    i = (k < lim) ? LO[k] - 1 : (CUR < NCH ? CSEP[CUR + 1] - 1 : n)
  }
  # <<, <<- and <<< at i (unquoted, not arithmetic)
  function heredoc(   j, c, dl, qd, q) {
    if (substr(s, i + 2, 1) == "<") { ws(); app("<<<"); i += 2; return }
    j = i + 2; HSt = 0
    if (substr(s, j, 1) == "-") { HSt = 1; j++ }
    while (substr(s, j, 1) ~ /[ \t]/) j++
    dl = ""; qd = 0; q = ""
    for (; j <= n; j++) {
      c = substr(s, j, 1)
      if (q != "") { if (c == q) q = ""; else if (q == "\"" && c == "\\") dl = dl substr(s, ++j, 1); else dl = dl c; continue }
      if (c ~ /[ \t\n;&|<>()]/) break
      if (c == "\\") { qd = 1; dl = dl substr(s, ++j, 1); continue }
      if (c == "\047" || c == "\"") { qd = 1; q = c; continue }
      dl = dl c
    }
    ws(); app(substr(s, i, j - i)); i = j - 1
    if (dl == "") return
    HN++; HD[HN] = dl; HS[HN] = HSt; HQ[HN] = qd; HSH[HN] = (SH[d] == 1); HDD[HN] = d
  }
  { s = $0; n = length(s); NL = 0; LO[0] = 1; L[0] = ""; LO[0] = 0; addlines(s); LO[1] = 1
    d = 0; T[0] = ""; Q[0] = ""; reset(0); out = ""; HN = 0; NCH = 0; CDEP[0] = 0; CUR = 0; BAD = ""
    i = 0
    while (1) {
      i++
      if (CUR < NCH && i == CSEP[CUR + 1]) { closeall(); CUR++; app("\n\002__SPL" CUR (CHL[CUR] ? "C" : "") "__\n"); continue }
      if (i > n) { closeall(); if (i > n) break; i--; continue }
      c = substr(s, i, 1)
      if (Q[d] == "\047") { app(c); if (c == "\047") Q[d] = ""; continue }
      if (Q[d] == "A") { app(c); if (c == "\\") app(substr(s, ++i, 1)); else if (c == "\047") Q[d] = ""; continue }
      if (c == "\\") { if (Q[d] == "") ws(); app(c substr(s, i + 1, 1)); i++; continue }
      if (Q[d] == "\"") {
        app(c)
        if (c == "\"") Q[d] = ""
        else if (c == "$" && substr(s, i + 1, 1) == "(") { if (substr(s, i + 2, 1) == "(" && arith_at(s, i)) { app("(("); i += 2; push("((") } else { app("("); i++; push("$(") } }
        else if (c == "$" && substr(s, i + 1, 1) == "[") { app("["); i++; push("$[") }
        else if (c == "\140") push("\140")
        continue
      }
      if (T[d] == "((" || T[d] == "$[") {   # arithmetic: no heredocs or command words ($( ) and backticks in it are commands)
        if (c == "\047" || c == "\"") { Q[d] = c; app(c); continue }
        if (c == "$" && substr(s, i + 1, 1) == "(") { if (substr(s, i + 2, 1) == "(" && arith_at(s, i)) { app("$(("); i += 2; push("((") } else { app("$("); i++; push("$(") }; continue }
        if (c == "$" && substr(s, i + 1, 1) == "[") { app("$["); i++; push("$["); continue }
        if (c == "\140") { app(c); push("\140"); continue }
        if (c == "(") PD[d]++
        else if (c == ")" && PD[d] > 0) PD[d]--
        else if (c == ")" && T[d] == "((") { app("))"); if (substr(s, i + 1, 1) == ")") i++; d--; continue }
        else if (c == "]" && T[d] == "$[") { app(c); d--; continue }
        app(c); continue
      }
      if (c == "\047" || c == "\"") {
        ws(); app(c)
        if (c == "\047" && substr(s, i - 1, 1) == "$" && substr(s, i - 2, 1) != "\\") Q[d] = "A"; else Q[d] = c
        continue
      }
      if (c == "#" && !WA[d]) { k = index(substr(s, i, (CUR < NCH ? CSEP[CUR + 1] : n + 1) - i), "\n"); if (!k) k = (CUR < NCH ? CSEP[CUR + 1] : n + 1) - i + 1; app(substr(s, i, k - 1)); i += k - 2; continue }
      if (c == "\140") {
        if (T[d] == "\140") { finish(d); app(c); d--; continue }
        ws(); app(c); push("\140"); continue
      }
      if (c == "$" && substr(s, i + 1, 1) == "(") {
        ws()
        if (substr(s, i + 2, 1) == "(" && arith_at(s, i)) { app("$(("); i += 2; push("((") } else { app("$("); i++; push("$(") }
        continue
      }
      if (c == "$" && substr(s, i + 1, 1) == "[") { ws(); app("$["); i++; push("$["); continue }
      if ((c == "<" || c == ">") && substr(s, i + 1, 1) == "(") { ws(); app(c "("); i++; push("$("); continue }
      if (c == "<" && substr(s, i + 1, 1) == "<") { heredoc(); continue }
      if (c == "(") {
        if (!WA[d]) {
          if (substr(s, i + 1, 1) == "(") { k = close_of(s, i); if (k <= n && substr(s, k - 1, 1) == ")" && close_of(s, i + 1) == k - 1) { app("(("); i++; push("(("); continue } }
          app(c); if (T[d] == "$(") PD[d]++; reset(d); continue
        }
        k = close_of(s, i); if (k > n) k = n; app(substr(s, i, k - i + 1)); i = k; continue   # arr=( ), a zsh group
      }
      if (c == ")") {
        finish(d)
        if (T[d] == "$(" && PD[d] == 0) { app(c); d--; continue }
        if (PD[d] > 0) PD[d]--
        app(c); reset(d); continue
      }
      if (c == " " || c == "\t") { finish(d); app(c); continue }
      if (c == "&" && WA[d] && substr(out, length(out)) ~ /[<>]/) { app(c); continue }
      if (c == "&" && !WA[d] && substr(s, i + 1, 1) == ">") { ws(); app(c); continue }
      if (c == "|" && WA[d] && substr(out, length(out)) == ">") { app(c); continue }
      if (c == "\n") { finish(d); app(c); if (HN) bodies(); reset(d); continue }
      if (c == ";" || c == "&" || c == "|") { finish(d); app(c); reset(d); continue }
      ws(); app(c)
    }
    if (mode != "bodies") { print substr(BAD, 2); printf "%s", out }
  }'
SPLICE=0
SHRE='(^|[^A-Za-z0-9_.-])((ba|z|da|k)?sh|env|trap)[[:space:]<]'
z=${cmd//\\/}; z=${z//\"/}; z=${z//\'/}   # as the shell reads the name: "bash", b\ash
[[ $z =~ $SHRE ]] && SPLICE=1
# Nesting past 32 levels of $( ), ${ }, ( ) or backticks (quotes followed per level): refused, as the passes
# below would take too long on it (one pass, linear).
z=$(printf '%s\n' "$cmd" | awk -v RS='\001' '
  { s = $0; n = length(s); d = 0; Q[0] = ""; T[0] = ""
    for (i = 1; i <= n; i++) {
      c = substr(s, i, 1)
      if (Q[d] == "\047") { if (c == "\047") Q[d] = ""; continue }
      if (c == "\\") { i++; continue }
      e = substr(s, i + 1, 1)
      if (c == "$" && (e == "(" || e == "{")) { d++; Q[d] = ""; T[d] = (e == "(") ? "(" : "{"; i++ }
      else if (Q[d] == "\"") { if (c == "\"") Q[d] = ""; else if (c == "\140") { d++; Q[d] = ""; T[d] = "\140" }; continue }
      else if (c == "\047" || c == "\"") { Q[d] = c; continue }
      else if (c == "\140") { if (d > 0 && T[d] == "\140") d--; else { d++; Q[d] = ""; T[d] = "\140" } }
      else if (c == "(" || c == "{") { d++; Q[d] = ""; T[d] = c }
      else if ((c == ")" && T[d] == "(") || (c == "}" && T[d] == "{")) { if (d > 0) d-- }
      if (d > 32) { printf "DEEP"; exit }
    } }') || pfail nesting
[ "$z" = DEEP ] && block "Blocked: this command nests \$( ), \${ }, ( ) or backticks more than 32 levels deep, too deep for the guard to check. Split it into simpler commands."
z=$(printf '%s\n' "$cmd" | awk -v RS='\001' -v mode=drop -v sh="$SPLICE" "$PREP_AWK") || pfail heredoc
shbad=${z%%$'\n'*}; raw=${z#*$'\n'}
pre=""
if [ -n "$shbad" ]; then
  while IFS= read -r w; do
    [ "$w" = trap ] && { pre+="- trap: its command string is made when the command runs (or uses escapes the guard can't read, or nests shells more than three deep), so it could change folder or write any file, a work.md too. Write the commands themselves in single quotes: trap 'rm -f \"\$tmp\"' EXIT."$'\n'; continue; }
    pre+="- $w -c: its command text is made when the command runs (or uses escapes the guard can't read, or nests shells more than three deep), so it could change folder or write any file, a work.md too. Write the commands themselves in a quoted string."$'\n'
  done < <(tr '\t' '\n' <<<"$shbad" | sort -u)
fi

# Quoted text and command substitutions (scan: what the targets are read from). Quoted words of path and glob
# characters lose their quotes ("src/a.js" -> src/a.js), so quoting a file name doesn't hide it; other quoted
# text becomes '_Q_', so "a -> b" isn't read as a redirect (and an empty '' stays empty: BSD sed -i '' has
# one). $'…' (escapes the guard doesn't decode) is read like '…' when it has no backslash, else it becomes
# $'_Q_': a name the guard can't read. A quoted ;, ( or ) becomes \; \( \) (find's -exec … \;).
# Command substitutions ($( ), backticks, <( ) and >( ), quoted or not) are lifted out: each becomes
# ${__CS<n>__} in its word and its text is appended after a line __LIFT<n>__, so a redirect inside "$(…)" is
# read (docs/work/2026-12-12-guard-runtime). The first output line names the ones whose value the guard knows:
# PWD ($(pwd)), TOP ($(git rev-parse --show-toplevel)), TMP ($(mktemp), in the temp folder), VAL:<pattern>
# ($(mktemp <template>)), PART (a value without /: $(date +FMT), $(basename …)), FD (<( ) and >( )).
# Arithmetic ($((…)), $[…]) becomes ${__AR__}. A double-quoted word of path characters and simple
# references ("$out", "$TMPDIR/x", "$(…)") is unquoted like a plain word; one holding another expansion
# becomes ${__RT__} followed by its literal text after the last expansion: a name made when the command runs.
# shellcheck disable=SC2016  # awk code, not shell
MASK_AWK=$CLOSE_AWK'
  function plainq(b) { return b ~ /^[]A-Za-z0-9_.\/@:+,=*?[-]+$/ }
  function flush_sq(b, ansi) {
    if (ansi && index(b, "\\")) return "$\047_Q_\047"
    if (b == "") return "\047\047"
    if (b == ";" || b == "(" || b == ")") return "\\" b
    if (plainq(b)) return b
    return "\047_Q_\047"
  }
  function rt_tail(b,   k, r) {
    if (b ~ /\$\{[^}]*[^A-Za-z0-9_#}\002]/) return ""
    k = 0; while ((r = index(substr(b, k + 1), "$")) > 0) k += r
    r = substr(b, k + 1)
    if (r ~ /^\{/) sub(/^\{[^}]*\}/, "", r); else if (r ~ /^[A-Za-z_]/) sub(/^[A-Za-z_][A-Za-z0-9_]*/, "", r); else r = substr(r, 2)
    gsub(/[^A-Za-z0-9_.\/@:+,=%-]/, "_", r)
    return r
  }
  # braced(b): $name written ${name}, so text glued after it stays text ("$TMP"DIR is ${TMP}DIR, not $TMPDIR)
  function braced(b,   r) {
    r = ""
    while (match(b, /\$[A-Za-z_][A-Za-z0-9_]*/)) { r = r substr(b, 1, RSTART - 1) "${" substr(b, RSTART + 1, RLENGTH - 1) "}"; b = substr(b, RSTART + RLENGTH) }
    return r b
  }
  # glue(o, t): o followed by t; a bare $name at the end of o is braced first when t starts with a name letter
  # ($TMP"DIR" is ${TMP}DIR)
  function glue(o, t) {
    if (t ~ /^[A-Za-z0-9_]/ && match(o, /\$[A-Za-z_][A-Za-z0-9_]*$/) && substr(o, RSTART - 1, 1) != "\\") o = substr(o, 1, RSTART - 1) "${" substr(o, RSTART + 1) "}"
    return o t
  }
  function flush_dq(b, lit, hasx) {
    if (b == "") return "\"\""
    if (!hasx) { if (lit) return "\"_Q_\""; if (b == ";" || b == "(" || b == ")") return "\\" b; if (plainq(b)) return b; return "\"_Q_\"" }
    if (!lit && b ~ /^([A-Za-z0-9_.\/@:+,=%-]|\$[A-Za-z_][A-Za-z0-9_]*|\$\{#?\002?[A-Za-z_][A-Za-z0-9_]*\}|\$[0-9$!?#*@-])+$/) return braced(b)
    return "${\002__RT__}" rt_tail(b)
  }
  function known(t,   x, y) {
    x = t; gsub(/^[ \t\n]+|[ \t\n]+$/, "", x)
    if (x ~ /^pwd( +-[LP])?$/) return "PWD"
    if (x ~ /^git +rev-parse +--show-toplevel$/) return "TOP"
    if (x ~ /^mktemp( +-[dqu]+| +-t +[A-Za-z0-9_.-]+| +--tmpdir)*$/) return "TMP"
    if (x ~ /^mktemp( +-[dqu]+)* +[A-Za-z0-9_.\/@:+,-]*XXX+$/) { y = x; sub(/^mktemp( +-[dqu]+)* +/, "", y); sub(/X+$/, "*", y); return "VAL:" y }
    if (x ~ /^basename( |$)/) return "PART"
    if (x ~ /^date( +-u)?( +["\047]?\+[^\/"\047]*["\047]?)?$/ && x !~ /%[Dxcrv+]/) return "PART"
    return ""
  }
  # lift(k, kind): the substitution whose ( (or opening backtick) is at k -> its token; POS: its last index
  function lift(k, kind,   e, id, o) {
    if (kind == "\140") { e = k + 1; while (e <= n && substr(s, e, 1) != "\140") { if (substr(s, e, 1) == "\\") e++; e++ } }
    else e = close_of(s, k)
    id = ++NCS; CLS[id] = (kind == "<(") ? "FD" : known(substr(s, k + 1, e - k - 1))
    o = mask_range(k + 1, (e > n ? n : e - 1), 0)
    LIFT[id] = o; POS = e
    return "${\002__CS" id "__}"
  }
  # arith(k): $(( at k-1: its substitutions are lifted, the rest dropped -> ${__AR__}
  function arith(k,   e) { e = close_of(s, k); mask_range(k + 2, (e > n ? n : e - 2), 1); POS = e; return "${\002__AR__}" }
  function brk(k,   e, dp, c) {
    dp = 0
    for (e = k; e <= n; e++) { c = substr(s, e, 1); if (c == "[") dp++; else if (c == "]") { dp--; if (!dp) break } }
    mask_range(k + 1, (e > n ? n : e - 1), 1); POS = e; return "${\002__AR__}"
  }
  function brace(k,   e, dp, c, q, o) {
    dp = 0; q = ""
    for (e = k; e <= n; e++) {
      c = substr(s, e, 1)
      if (q == "\047") { if (c == "\047") q = ""; continue }
      if (c == "\\") { e++; continue }
      if (q == "\"") { if (c == "\"") q = ""; continue }
      if (c == "\047" || c == "\"") { q = c; continue }
      if (c == "{") dp++
      else if (c == "}") { dp--; if (!dp) break }
    }
    o = mask_range(k + 1, (e > n ? n : e - 1), 1); POS = e
    return "${" o "}"
  }
  function mask_dq(k, b,   e, c, body, lit, hasx, nx) {
    body = ""; lit = 0; hasx = 0
    for (e = k + 1; e <= b; e++) {
      c = substr(s, e, 1)
      if (c == "\"") break
      if (c == "\\" && e < b) { nx = substr(s, e + 1, 1); if (nx == "$" || nx == "\140") lit = 1; if (nx != "\n") body = body nx; e++; continue }
      if (c == "$") {
        nx = substr(s, e + 1, 1)
        if (nx == "(" && substr(s, e + 2, 1) == "(" && arith_at(s, e)) { body = body arith(e + 1); e = POS; hasx = 1; continue }
        if (nx == "(") { body = body lift(e + 1, "$("); e = POS; hasx = 1; continue }
        if (nx == "[") { body = body brk(e + 1); e = POS; hasx = 1; continue }
        if (nx == "{") { body = body brace(e + 1); e = POS; hasx = 1; continue }
        if (nx ~ /[A-Za-z0-9_$!?#*@-]/) hasx = 1
        body = body c; continue
      }
      if (c == "\140") { body = body lift(e, "\140"); e = POS; hasx = 1; continue }
      body = body c
    }
    POS = e
    return flush_dq(body, lit, hasx)
  }
  # mask_range(a, b, nc): s[a..b], unquoted (nc: no comments, inside ${…} and arithmetic)
  function mask_range(a, b, nc,   k, c, o, nx, e, ansi) {
    o = ""
    for (k = a; k <= b; k++) {
      c = substr(s, k, 1)
      # a comment (# at the start of a word) runs to the end of its line: quotes in it are not quotes
      if (!nc && c == "#" && (k == 1 || substr(s, k - 1, 1) ~ /[ \t\n;&|(]/)) { e = index(substr(s, k, b - k + 1), "\n"); if (!e) break; k = k + e - 2; continue }
      if (c == "\\") { o = o c substr(s, k + 1, 1); k++; continue }
      if (c == "\047") {
        ansi = (substr(o, length(o)) == "$" && substr(o, length(o) - 1, 1) != "\\")
        if (ansi) o = substr(o, 1, length(o) - 1)
        for (e = k + 1; e <= b && substr(s, e, 1) != "\047"; e++) if (ansi && substr(s, e, 1) == "\\") e++
        o = glue(o, flush_sq(substr(s, k + 1, e - k - 1), ansi)); k = e; continue
      }
      if (c == "\"") {
        # $"…" (a locale string) is read as "…"
        if (substr(o, length(o)) == "$" && substr(o, length(o) - 1, 1) != "\\") o = substr(o, 1, length(o) - 1)
        o = glue(o, mask_dq(k, b)); k = POS; continue
      }
      nx = substr(s, k + 1, 1)
      if (c == "$" && nx == "(" && substr(s, k + 2, 1) == "(" && arith_at(s, k)) { o = o arith(k + 1); k = POS; continue }
      if ((c == "$" || c == "<" || c == ">") && nx == "(") { o = o lift(k + 1, c == "$" ? "$(" : "<("); k = POS; continue }
      if (c == "$" && nx == "[") { o = o brk(k + 1); k = POS; continue }
      if (c == "$" && nx == "{") { o = o brace(k + 1); k = POS; continue }
      if (c == "\140") { o = o lift(k, "\140"); k = POS; continue }
      o = o c
    }
    return o
  }
  { s = $0; n = length(s); NCS = 0
    o = mask_range(1, n, 0)
    h = ""; for (id = 1; id <= NCS; id++) if (CLS[id] != "") h = h " " id "=" CLS[id]
    print substr(h, 2)
    printf "%s", o
    for (id = 1; id <= NCS; id++) printf "\n\002__LIFT%d__\n%s", id, LIFT[id]
  }'
z=$(printf '%s\n' "$raw" | awk -v RS='\001' "$MASK_AWK") || pfail quote
CSK=${z%%$'\n'*}; scan=${z#*$'\n'}

# Refusals found before the targets (in every phase), as reason lines (pre, above).
# zsh glob syntax the guard reads as a glob (any of it only adds matches, so it is read as *): a numeric
# range <n-m> next to a word (F-<->), and a group glued to a word, with an optional ksh prefix @ * + ? !
# (docs/work/(F-1|x)/, w(o)rk.md, @(work).md, work.md(.)). Not groups: $( $(( <( >( =( \( and name() (a
# function). A glued group holding a space, a / or another group, or without its ), can't be read: refused.
case "$scan" in *'<'*'>'*)
  scan=$(printf '%s\n' "$scan" | sed -E 's/([^[:space:];&|<>()])<[0-9]*-[0-9]*>/\1*/g; s/<[0-9]*-[0-9]*>([^[:space:];&|<>()])/*\1/g') || pfail glob ;;
esac
case "$scan" in *'('*)
  z=$(printf '%s\n' "$scan" | awk -v RS='\001' '
    function word_at(i,   a, b) {
      a = i; while (a > 1 && substr(s, a - 1, 1) !~ /[ \t\n;&|]/) a--
      b = i; while (b <= n && substr(s, b, 1) !~ /[ \t\n;&|]/) b++
      return substr(s, a, b - a)
    }
    { s = $0; n = length(s); out = ""; bad = ""
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        if (c == "\\") { out = out c substr(s, i + 1, 1); i++; continue }
        p = (i > 1) ? substr(s, i - 1, 1) : " "
        if (c != "(" || p ~ /[ \t\n;&|<>()$=\\`]/ || substr(s, i + 1, 1) == ")") { out = out c; continue }
        if (p ~ /[@*+?!]/) out = substr(out, 1, length(out) - 1)
        w = word_at(i); ok = 1
        while (c == "(") {   # the group, and any group (qualifier) right after it
          dp = 0
          for (k = i; k <= n; k++) {
            ch = substr(s, k, 1)
            if (ch == "\\") { k++; continue }
            if (ch == "(") { dp++; if (dp > 1) ok = 0 }
            else if (ch == ")") { dp--; if (dp == 0) break }
            else if (ch ~ /[ \t\n\/]/) ok = 0
          }
          if (dp > 0) { ok = 0; k = i; while (k <= n && substr(s, k, 1) !~ /[ \t\n;&|]/) k++; k-- }
          i = k; c = substr(s, i + 1, 1); if (c == "(") i++
        }
        out = out "*"
        if (!ok) bad = bad "\t" w
      }
      print substr(bad, 2); printf "%s", out }') || pfail group
  zbad=${z%%$'\n'*}; scan=${z#*$'\n'}
  if [ -n "$zbad" ]; then
    while IFS= read -r w; do
      pre+="- $w: zsh pattern syntax the guard can't read (a group holding a space, a / or another group). Name the files, or use * ? [ ] { }."$'\n'
    done < <(tr '\t' '\n' <<<"$zbad")
  fi ;;
esac

# Fast path: nothing here can write a file. The text is read as the shell reads names (\rm, s''ed, /bin/rm);
# a command name the guard must check first ($…, `…`, eval) sends it on to the command words.
norm=${scan//\\/}; norm=${norm//"''"/}; norm=${norm//'""'/}
P='(^|[;&|[:space:](`])([^[:space:];&|()`]*/)?'
WRITES="(>|${P}(sed|perl)[[:space:]].*-[a-z]*i|${P}(tee|cp|mv|rm|rmdir|touch|truncate|patch|install|ln)([[:space:]]|$)|${P}git[[:space:]]([^;&|]*[[:space:]])?(apply|am|checkout|restore|stash|rm|mv|clean|reset)([[:space:]]|$)|${P}find[[:space:]].*[[:space:]]-(delete|exec|execdir|ok|okdir|fprint|fprint0|fprintf|fls)([[:space:]]|$)|${P}time[[:space:]]([^;&|]*[[:space:]])?(-o|--output))"
writes=false; [[ $norm =~ $WRITES ]] && writes=true
case "$raw" in *'$'* | *'`'* | *eval*) ;; *) case "$norm" in *eval*) ;; *) $writes || [ -n "$pre" ] || exit 0 ;; esac ;; esac

# The command words (the first word of each simple command, inside $( ), backticks and <( ) too). eval runs
# text the guard can't read, and a name made when the command runs ($EDITOR, $(printf c)d) could be cd, sed
# -i or rm: both refused. A name followed by a plain last part ($HOME/bin/tool) runs a program by its path,
# in a child process: allowed. A shell function, alias or sourced file (source, ., or a name that is no
# keyword, builtin or program here) may change folder, so it counts as a cd (below).
CDLIKE=false; CDNAME=""
known() {   # known NAME -> 0 if NAME is a keyword, a builtin or a program, or a zsh builtin that doesn't change folder
  case "$1" in
    if | then | else | elif | fi | case | esac | for | select | while | until | do | done | in | function | time | coproc | '{' | '}' | '!' | '[[' | ']]') return 0 ;;
    print | setopt | unsetopt | autoload | whence | where | which | rehash | noglob | emulate | zmodload | typeset | functions | bindkey | compdef | zstyle) return 0 ;;
  esac
  type -P -- "$1" >/dev/null 2>&1 && return 0
  case "$(type -t -- "$1" 2>/dev/null)" in builtin | keyword) return 0 ;; esac
  return 1
}
ev=false
s1=$(printf '%s\n' "$raw" | awk -v RS='\001' "$CLOSE_AWK$WRAP_AWK"'
  # S1: the command words. Input: the command with heredoc bodies dropped and quotes kept (one record).
  # Prints one line per simple command: its first word: "N\t<name>" (a plain name), "P\t<last part>" (a program
  # named by a path: it runs in a child process), "R\t<word>" (a name made when the command runs).
  # Contexts (d): the command itself, $( ), ` `, <( ) and >( ); each has its own word, quote state, and
  # whether the next word is the first of a command (EX).
  function push(t) { d++; P0[d] = i + 1; T[d] = t; W[d] = ""; EX[d] = (t != "(("); Q[d] = ""; LS[d] = 0; SK[d] = 0; SUB[d] = 0; AD[d] = 0; WP[d] = ""; WV[d] = 0; XQ[d] = 0 }
  function plain(s) { return !(index(s, "$") || index(s, "`") || index(s, "\\") || index(s, "\047") || index(s, "\"") || s ~ /[ \t\n]/) }
  # the name the shell reads: backslashes and empty quotes dropped, quotes around plain text dropped
  function norm(w,   i, n, c, q, body, out) {
    out = ""; q = ""; n = length(w)
    for (i = 1; i <= n; i++) {
      c = substr(w, i, 1)
      if (q == "") {
        if (c == "\\") { if (i < n) out = out substr(w, i + 1, 1); i++; continue }
        if (c == "\047" || c == "\"") { q = c; body = ""; continue }
        out = out c
      } else if (c == q) { out = out (plain(body) ? body : q body q); q = ""
      } else if (q == "\"" && c == "\\" && i < n) { body = body c substr(w, i + 1, 1); i++
      } else body = body c
    }
    if (q != "") out = out q body
    return out
  }
  function pop() { d--; W[d] = W[d] substr(s, P0[d + 1], i - P0[d + 1]) }
  function finish(dd,   w, ls, n, base, tail) {
    w = W[dd]; ls = LS[dd]; W[dd] = ""; LS[dd] = 0
    if (w == "" || !EX[dd]) return
    if (SK[dd]) { SK[dd] = 0; return }
    if (w ~ /^[0-9]*[<>]/) {   # a redirect; an operator alone takes the next word with it
      if (w ~ /^[0-9]*(<<<|<<-|<<|<>|<&|<|>>|>&|>\||>)$/) SK[dd] = 1
      return
    }
    if (w ~ /^[A-Za-z_][A-Za-z0-9_]*(\[[^]]*\])?\+?=/) return   # an assignment
    n = norm(w)
    if (w ~ "^\002__(SH|SPL)[0-9]*C?__$") return   # marks made by PREP_AWK
    if (wrap(n, dd)) return   # wrappers (sudo, nohup, timeout 5, xargs -I{} …) and their options
    if (n ~ /^(if|then|else|elif|do|while|until|\{|!)$/ || n ~ /^-/) return
    EX[dd] = 0
    gsub(/\n/, " ", w)
    if (!plain(n)) {
      if (ls > 0) { tail = norm(substr(w, ls + 1)); if (tail != "" && plain(tail) && index(tail, "/") == 0) { print "P\t" tail; return } }
      print "R\t" w; return
    }
    base = n; sub(/.*\//, "", base)
    if (index(n, "/")) print "P\t" base; else print "N\t" base
  }
  { s = $0; n = length(s); d = 0; T[0] = ""; W[0] = ""; EX[0] = 1; Q[0] = ""; LS[0] = 0; SK[0] = 0; SUB[0] = 0
    for (i = 1; i <= n; i++) {
      c = substr(s, i, 1)
      if (Q[d] == "\047") { W[d] = W[d] c; if (c == "\047") Q[d] = ""; continue }
      if (c == "\\") { if (substr(s, i + 1, 1) != "\n") W[d] = W[d] c substr(s, i + 1, 1); i++; continue }
      if (Q[d] == "\"") {
        W[d] = W[d] c
        if (c == "\"") Q[d] = ""
        else if (c == "$" && substr(s, i + 1, 1) == "(" && !(substr(s, i + 2, 1) == "(" && arith_at(s, i))) { W[d] = W[d] "("; i++; push("$(") }
        else if (c == "`") push("`")
        continue
      }
      if (c == "\047" || c == "\"") { Q[d] = c; W[d] = W[d] c; continue }
      if (c == "`") {
        if (T[d] == "`") { finish(d); pop(); W[d] = W[d] c } else { W[d] = W[d] c; push("`") }
        continue
      }
      # arithmetic, $((…)) and ((…)): a context whose words are never command words ($( ) and ` ` in it are)
      if (c == "$" && substr(s, i + 1, 2) == "((" && arith_at(s, i)) { W[d] = W[d] "$(("; i += 2; push("(("); continue }
      if (T[d] == "((" && c == "(") { AD[d]++; W[d] = W[d] c; continue }
      if (T[d] == "((" && c == ")") {
        if (AD[d] > 0) { AD[d]--; W[d] = W[d] c; continue }
        finish(d); pop(); W[d] = W[d] "))"; if (substr(s, i + 1, 1) == ")") i++
        continue
      }
      if ((c == "$" || ((c == "<" || c == ">") && T[d] != "((")) && substr(s, i + 1, 1) == "(") { W[d] = W[d] c "("; i++; push("$("); continue }
      if (c == ")") {
        if (T[d] == "$(") { finish(d); pop(); W[d] = W[d] c; continue }
        if (SUB[d] > 0) { finish(d); SUB[d]-- } else W[d] = ""   # a subshell ends; else a case pattern
        EX[d] = 1; continue
      }
      if (c == "(") {
        if (W[d] == "") {
          if (substr(s, i + 1, 1) == ")") { i++; EX[d] = 1; continue }   # name (): a function definition
          # ((…)): arithmetic (for ((…)) too), when its )) closes both; ((cd x); y) is two subshells
          if (substr(s, i + 1, 1) == "(") { k = close_of(s, i); if (k <= n && substr(s, k - 1, 1) == ")" && close_of(s, i + 1) == k - 1) { EX[d] = 0; W[d] = "(("; i++; push("(("); continue } }
          if (EX[d]) SUB[d]++
          continue
        }
        if (substr(s, i + 1, 1) == ")" && W[d] !~ /=$/) { W[d] = ""; i++; EX[d] = 1; continue }   # name(): a function
        k = close_of(s, i); W[d] = W[d] substr(s, i, k - i + 1); i = k; continue   # arr=( ), or a zsh group
      }
      if (c == " " || c == "\t") { finish(d); continue }
      if (c == "&" && (W[d] ~ /[<>]$/ || (W[d] == "" && substr(s, i + 1, 1) == ">"))) { W[d] = W[d] c; continue }
      if (c == "|" && W[d] ~ />$/) { W[d] = W[d] c; continue }
      if (c == "\n" || c == ";" || c == "&" || c == "|") { finish(d); EX[d] = (T[d] != "(("); SK[d] = 0; WP[d] = ""; WV[d] = 0; XQ[d] = 0; continue }
      if (c == "#" && W[d] == "") { k = index(substr(s, i), "\n"); if (k == 0) break; i = i + k - 2; continue }
      W[d] = W[d] c
      if (c == "/") LS[d] = length(W[d])
    }
    while (d > 0) { finish(d); d-- }
    finish(0) }') || pfail command-word
while IFS=$'\t' read -r kind w; do
  case "$kind" in
    R) pre+="- $w: a command name made when the command runs; the guard can't tell what it runs (cd, sed -i, rm …). Write the command's name; a path to a program is fine."$'\n' ;;
    N) case "$w" in
         eval) $ev || pre+="- eval: it runs text the guard can't read, which could change folder or write any file (a work.md too). Run the command itself, without eval."$'\n'; ev=true ;;
         source | .) $CDLIKE || CDNAME=$w; CDLIKE=true ;;
         *) $CDLIKE || known "$w" || { CDLIKE=true; CDNAME=$w; } ;;
       esac ;;
  esac
done <<<"$s1"
$writes || { [ -z "$pre" ] && exit 0; block "Blocked: this shell command can't be checked by the Oomm process guard.
$pre
Don't work around this with another command or tool; write the command so the guard can read it, or ask the user."; }

# Redirect forms the split below would cut (it splits at | and &): >| and >! (clobber) become >, zsh's >>|
# and >>! become >>, and >&file (stdout and stderr into a file) becomes > file. >&2, 2>&1 and >&- stay.
scan=$(printf '%s\n' "$scan" | sed -E 's/>>[|!]/>>/g; s/>[|!]/>/g; s/>&([[:space:]]*)([^0-9[:space:]-])/> \2/g') || pfail redirect

# A cd (or pushd, popd) anywhere in the command means the shell may no longer be where the command
# started, and the guard can't tell where it is: the cd may not run, may fail, may run in a child process
# (env cd) or may go somewhere else (CDPATH). So every relative target (~+ too: it's the folder after the
# cd) is then judged as "could be any file" (__ANY_CD__: like __ANY__, with its own message), or refused
# in every phase when its name could be a work.md (__WORKMD_CD__: WORK.md, w*, *), or when a folder it
# removes, moves or replaces could be a work item's or hold them (__FOLDER_CD__: ., .., docs, work, an
# item's id, or a folder holding a work.md copied there); absolute ones and ~/… are judged as written.
# Spellings the shell reads as cd (\cd, c\d, cd'', cd${IFS}x, {cd,x}) count too, and so does a cd to the
# folder the command already runs in, and a shell function, alias or sourced file (CDLIKE above).
#
# ~, ~/…, $HOME and ${HOME}/… are the home folder, unless HOME is unset or not absolute, or the command
# could change it (it names HOME other than as $HOME or ${HOME}): then any file. ~user and ~- are any file.
HOME_OK=false
case "$scan" in *'~'* | *HOME*)
  case "${HOME:-}" in /*)
    printf '%s\n' "$cmd" | sed -e 's/\${HOME}//g' -e 's/\$HOME//g' | grep -Eq '(^|[^A-Za-z0-9_])HOME([^A-Za-z0-9_]|$)' || HOME_OK=true ;;
  esac ;;
esac
# out TARGET [KIND] [FLAGS]: one target line. KIND: n (a folder may land here), g:<source> (git restores it
# from <source>), c:[x] (git clean), p (a git rm pattern that can't name a work.md). FLAGS: l (a link lands
# here), f (a folder removed, moved or replaced: the after-cd folder check), w (the folder copied or moved
# here holds a work.md), a (judged as after a cd: git --git-dir/--work-tree).
out() { printf '%s\t%s\t%s\n' "$1" "${2:--}" "${3:--}"; }
emit() {   # emit TARGET AFTER_CD KIND FLAGS -> "TARGET<tab>KIND<tab>FLAGS", with ~, zsh syntax and markers worked out
  local t=$1 acd=$2 k=${3:--} fl=${4:--} last nm hit c
  case "$t" in "$MK"*) printf '%s\t%s\t%s\n' "$t" "$k" "$fl"; return ;; esac
  case "$fl" in *a*) acd=true ;; esac
  # ~ and $HOME, matched as written ($HO\ME and $HO''ME are $HO followed by ME, not $HOME); where the guard
  # can't tell where they are (the command could change HOME; ~+ after a cd; ~-, ~user), a name made when the
  # command runs: judged by its last part (rt_emit)
  # shellcheck disable=SC2088  # matching the literal words ~/ and $HOME/ that the command carries
  case "$t" in
    '~' | '$HOME' | '${HOME}') if $HOME_OK; then t=$HOME; else t="\${${MK}__TILDE__}"; fi ;;
    '~/'* | '$HOME/'* | '${HOME}/'*) if $HOME_OK; then t="${HOME%/}/${t#*/}"; else t="\${${MK}__TILDE__}/${t#*/}"; fi ;;
    '~+' | '~+/'*) if $acd; then t="\${${MK}__TILDE__}${t#\~+}"; else t="$PWD${t#\~+}"; fi ;;
    '~'*) case "$t" in */*) t="\${${MK}__TILDE__}/${t#*/}" ;; *) t="\${${MK}__TILDE__}" ;; esac ;;
  esac
  # the name the shell reads: wor\k.md, work.md"" and work.md'' are work.md
  case "$t" in *\\* | *"''"* | *'""'*) t=$(printf '%s' "$t" | sed -e 's/\\\(.\)/\1/g' -e "s/''//g" -e 's/""//g') ;; esac
  [ -n "$t" ] || return 0
  # zsh's EXTENDED_GLOB, read as globs: x~y (except: only narrows) is x; X# and X## (any number of X) are *;
  # a path part holding ^ (anything but) is *
  case "$t" in ?*[~#^]*) t=$(printf '%s' "$t" | sed -E -e 's@(.)~[^/]*@\1@g' -e 's@[^/]##?@*@g' -e 's@(^|/)[^/]*\^[^/]*@\1*@g') ;; esac
  # a name the guard can't read ($'\x77…'): any file, and its unread part could be any name (*)
  case "$t" in *"\$'_Q_'"*)
    if $acd; then printf '\002__ANY_CD__\t%s\t%s\n' "$k" "$fl"; else printf '\002__ANY__\t%s\t%s\n' "$k" "$fl"; fi
    t=${t//"\$'_Q_'"/*} ;;
  esac
  # a name made when the command runs: the run-time rule
  case "$t" in *'$'*) rt_emit "$t" "$k" "$fl"; return ;; esac
  case "$t" in
    "$MK"__ANY__ | "$MK"__ANY_CD__ | /*) ;;
    "'_Q_'" | '"_Q_"') t=${MK}__ANY__ ;;
    *) if $acd; then   # relative after a cd: refused in every phase if it could be a work item's folder or a work.md
         # git checkout/restore of what could be a folder holding work items (., .., docs, work, an item id,
         # a path through .., a glob or a name the guard can't read): refused while a work.md differs from the
         # source (__RESTORE_CD__); a name that could be a work.md is __WORKMD_CD__ below
         case "$k" in g:*)
           nm=${t%/}; nm=${nm##*/}; hit=false
           case "/$t/" in */../* | *[*?[]* | *_Q_* | *'$'* | *'`'*) hit=true ;; esac
           last=$(name_fold "$nm" | sed -E 's/\{[^}]*\}/*/g')
           case "$last" in "" | . | ..) hit=true ;; esac
           # shellcheck disable=SC2254  # $last is a pattern on purpose
           $hit || for c in docs work $ITEM_IDS; do case "$c" in $last) hit=true; break ;; esac; done
           if $hit; then printf '\002__RESTORE_CD__\t%s\t-\n' "$k"; fi ;;
         esac
         case "$fl" in *f*)
           nm=${t%/}; nm=${nm##*/}; hit=false
           case "$fl" in *w*) hit=true ;; esac
           last=$(name_fold "$nm" | sed -E 's/\{[^}]*\}/*/g')
           case "$last" in "" | . | ..) hit=true ;; esac
           # shellcheck disable=SC2254  # $last is a pattern on purpose
           $hit || for c in docs work $ITEM_IDS; do case "$c" in $last) hit=true; break ;; esac; done
           if $hit; then printf '\002__FOLDER_CD__%s\t-\t-\n' "$nm"; return; fi ;;
         esac
         last=$(name_fold "${t##*/}" | sed -E 's/\{[^}]*\}/*/g')
         # shellcheck disable=SC2254,SC2194  # $last is a pattern on purpose
         case work.md in $last) t=${MK}__WORKMD_CD__ ;; *) t=${MK}__ANY_CD__ ;; esac
       fi ;;
  esac
  printf '%s\t%s\t%s\n' "$t" "$k" "$fl"
}
emit_all() {   # emit_all GIT_DIR AFTER_CD AS_CD: emit each "TARGET[<tab>KIND[<tab>FLAGS]]" line on stdin
  local line t k fl
  while IFS= read -r line; do
    t=${line%%$'\t'*}; k=-; fl=-
    case "$line" in *$'\t'*)
      line=${line#*$'\t'}; k=${line%%$'\t'*}
      case "$line" in *$'\t'*) fl=${line#*$'\t'} ;; esac ;;
    esac
    # git -C <dir>: its operands are relative to <dir>
    if [ -n "$1" ]; then
      # shellcheck disable=SC2088  # matching the literal words ~ and $HOME that the command carries
      case "$t" in /* | "$MK"* | "'_Q_'" | '"_Q_"' | '~'* | '$HOME'* | '${HOME}'*) ;; *) t="$1/$t" ;; esac
    fi
    $3 && fl+=a
    emit "$t" "$2" "$k" "$fl"
  done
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
# patch_file NAME BASE -> REPLY: the readable patch file (or mbox folder) NAME names, relative to BASE if
# given; fails for a name the guard can't read (-, quoted text, $, a glob), one relative to an unknown folder
# (after a cd), or one that isn't there
patch_file() {
  local f=$1
  case "$f" in - | '' | *_Q_* | *'$'* | *'`'* | *[*?[]*) return 1 ;; esac
  # shellcheck disable=SC2088  # matching the literal word ~/ that the command carries
  case "$f" in
    '~/'*) $HOME_OK || return 1; f="${HOME%/}/${f#\~/}" ;;
    '~'*) return 1 ;;
    /*) ;;
    *) $after_cd && return 1; ${gunk:-false} && return 1; [ -z "$2" ] || f="$2/$f" ;;
  esac
  { [ -f "$f" ] || [ -d "$f" ]; } && [ -r "$f" ] || return 1
  REPLY=$f
}
# cap_paths PREFIX BOTH: the paths on stdin (one per line) as targets, PREFIX before each, and also from the
# repository root if BOTH. Over 1,000 distinct paths, so the cost stays bounded: the paths whose name is a
# work.md or that are symlinks, and the repository folder as code (__ANY__) unless every other path is always
# editable (docs/, the process files) or untracked and git-ignored (docs/work/2026-12-12-guard-runtime), judged
# in one batch.
cap_paths() {
  local pp p lk
  pp=$(tr '\001\002' '??' | sort -u)   # a name read from a file or git can't hold the guard's own bytes (MK)
  [ -n "$pp" ] || return 0
  if [ "$(wc -l <<<"$pp")" -gt 1000 ]; then
    cap_rest "$1" "$2" <<<"$pp" || echo "${MK}__ANY__"
    # paths that are symlinks are judged one by one too (docs/l.md -> work/F-1/work.md)
    lk=$(while IFS= read -r p; do
           if [ -L "$1$p" ] || { $2 && [ -L "$ROOT/$1$p" ]; }; then printf '%s\n' "$p"; fi
         done <<<"$pp")
    pp=$({ kfold_stream <<<"$pp" | grep -iE '(^|/)work\.md$'; printf '%s\n' "$lk"; } | sort -u)
  fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    p=$1$p
    if $2; then printf '%s/%s\n' "$ROOT" "$p"; fi
    printf '%s\n' "$p"
  done <<<"$pp"
}
# cap_rest PREFIX BOTH: 0 if every path on stdin (PREFIX before each, from the folder the command runs in, and
# from the repository root if BOTH) is always editable or untracked and git-ignored: one grep, one git
# check-ignore and one git ls-files. An absolute path, a .., a symlink (the path or a folder on the way), or a
# folder the guard can't place: 1.
cap_rest() {
  local pp base="" rels x ign d
  pp=$(cat)
  case "$1" in "$ROOT"/) ;; /*) return 1 ;; *)
    if ! [ "$PWD" -ef "$ROOT" ]; then case "$PWD" in "$ROOT"/*) base=${PWD#"$ROOT"/}/ ;; *) return 1 ;; esac; fi
    base=$base$1 ;;
  esac
  case $'\n'"$pp" in *$'\n'/*) return 1 ;; esac
  grep -qE '(^|/)\.\.(/|$)' <<<"$pp" && return 1
  rels=$(awk -v b="$base" '{ print b $0 }' <<<"$pp")
  case "$1" in "$ROOT"/) ;; *) if $2; then rels+=$'\n'$(awk -v b="$1" '{ print b $0 }' <<<"$pp"); fi ;; esac
  rels=$(sed -e 's#/\./#/#g' -e 's#^\./##' <<<"$rels")
  while IFS= read -r d; do
    [ -n "$d" ] && [ -L "$ROOT/$d" ] && return 1
  done < <(awk -F/ '{ q = ""; for (i = 1; i <= NF; i++) { q = q (i > 1 ? "/" : "") $i; if (!(q in S)) { S[q] = 1; print q } } }' <<<"$rels")
  x=$(grep -vE "$EXEMPT_REGEX" <<<"$rels" | sed '/^$/d')
  [ -n "$x" ] || return 0
  ign=$(tr '\n' '\0' <<<"$x" | git -C "$ROOT" check-ignore -z --stdin 2>/dev/null | tr '\0' '\n' | sed '/^$/d')
  [ -n "$ign" ] || return 1
  [ -z "$(grep -vxF -f <(printf '%s\n' "$ign") <<<"$x")" ] || return 1
  [ -z "$(while IFS= read -r d; do printf ':(literal)%s\0' "$d"; done <<<"$ign" | xargs -0 git -C "$ROOT" ls-files -- 2>/dev/null)" ]
}
# find (docs/work/2026-12-12-guard-runtime) is judged by the files it could match, not by its start folders
# (find . -name '*.pyc' -delete is allowed while code is blocked when only ignored files match). The files: one
# git ls-files of the start folders inside the repository (tracked, and untracked not ignored: the ones the
# guard could refuse), kept by -name/-iname and -type in a plain AND chain (any -o, !, ( or , keeps them all;
# other tests are ignored, which only adds matches); the folders from each start to them too for -delete
# (without -type f), -exec rm -r/rmdir and -type d, as folder targets. -delete writes them; -exec/-execdir/
# -ok/-okdir CMD … runs CMD as its own command with {} standing for them (a shell's -c string there is
# read with {} as a name made at run time); -fprint, -fprint0, -fprintf and -fls write their file. With -L or
# -follow each start folder is judged as a folder. A start folder the guard can't place (after a cd, a name
# made at run time) gives <start>/<the -name pattern, or *>, judged by the after-cd or run-time rule.
# FIND_AWK: input the paths (from the repository root); -v chain (1: a plain AND chain; not named "and", a
# gawk builtin), type, dirs (1: list the folders too); in the environment (BSD awk -v can't hold a newline)
# FIND_STARTS and FIND_PATS, one per line ("-name P" or "-iname P"); output "F\t<path>" and "D\t<folder>".
# shellcheck disable=SC2016  # awk code, not shell
FIND_AWK='
  function g2r(p,   i, c, r, m, j, cls) {
    r = "^"; m = length(p)
    for (i = 1; i <= m; i++) {
      c = substr(p, i, 1)
      if (c == "\\" && i < m) { c = substr(p, ++i, 1); r = r (c ~ /[A-Za-z0-9]/ ? c : "\\" c); continue }
      if (c == "*") r = r ".*"
      else if (c == "?") r = r "."
      else if (c == "[") {
        j = index(substr(p, i + 1), "]")
        if (j > 1) { cls = substr(p, i + 1, j - 1); if (substr(cls, 1, 1) == "!") cls = "^" substr(cls, 2); r = r "[" cls "]"; i += j }
        else r = r "\\["
      }
      else if (index(".+(){}|^$]", c)) r = r "\\" c
      else r = r c
    }
    return r "$"
  }
  function ok(nm,   k, x) {
    if (chain != "1") return 1
    for (k = 1; k <= np; k++) { if (PP[k] == "") continue; x = IC[k] ? tolower(nm) : nm; if (x !~ RX[k]) return 0 }
    return 1
  }
  BEGIN {
    ns = split(ENVIRON["FIND_STARTS"], S, "\n"); np = split(ENVIRON["FIND_PATS"], PP, "\n")
    for (k = 1; k <= np; k++) { if (PP[k] == "") continue; IC[k] = (substr(PP[k], 1, 2) == "-i"); RX[k] = g2r(substr(PP[k], index(PP[k], " ") + 1)); if (IC[k]) RX[k] = tolower(RX[k]) }
  }
  { p = $0; nm = p; sub(/.*\//, "", nm)
    if (!(chain == "1" && type == "d") && ok(nm)) print "F\t" p
    if (dirs != "1") next
    for (k = 1; k <= ns; k++) {
      st = S[k]; if (st == "") continue
      if (st == ".") { q = ""; rest = p } else if (index(p, st "/") == 1) { q = st; rest = substr(p, length(st) + 2) } else continue
      if (q != "" && !(q in SEEN)) { SEEN[q] = 1; b = q; sub(/.*\//, "", b); if (ok(b)) print "D\t" q }
      m = split(rest, R, "/")
      for (j = 1; j < m; j++) { q = (q == "" ? "" : q "/") R[j]; if (!(q in SEEN)) { SEEN[q] = 1; if (ok(R[j])) print "D\t" q } }
    } }'
find_targets() {
  local follow=false starts=() and=1 pats="" type="" del=false execs=() a sub x s p r rels="" unks=() pat='*' dirs=0 rmd=false list files fdirs line nested act=false rmw
  while [ $# -gt 0 ]; do
    case "$1" in
      -H | -P | -E | -X | -s | -x | -d) shift ;;
      -L) follow=true; shift ;;
      -f) [ $# -gt 1 ] && starts+=("$2"); shift; [ $# -gt 0 ] && shift ;;
      -D) shift; [ $# -gt 0 ] && shift ;;
      -O*) shift ;;
      *) break ;;
    esac
  done
  while [ $# -gt 0 ]; do case "$1" in -* | "$MK"__LP__ | "$MK"__RP__ | '!' | ,) break ;; esac; starts+=("$1"); shift; done
  [ ${#starts[@]} -gt 0 ] || starts=(.)
  while [ $# -gt 0 ]; do
    a=$1; shift
    case "$a" in
      -o | -or | '!' | -not | "$MK"__LP__ | "$MK"__RP__ | ,) and=0 ;;
      -follow) follow=true ;;
      # tests after the first action don't narrow what it acts on (find x -delete -name y deletes all)
      -name | -iname) [ $# -gt 0 ] && { $act || pats+="$a $1"$'\n'; shift; } ;;
      -type | -xtype) $act || type=${1:-}; [ $# -gt 0 ] && shift ;;
      -delete) del=true; act=true ;;
      -fprint | -fprint0 | -fls) act=true; [ $# -gt 0 ] && { out "$1"; shift; } ;;
      -fprintf) act=true; [ $# -gt 0 ] && { out "$1"; shift; }; [ $# -gt 0 ] && shift ;;
      -exec | -execdir | -ok | -okdir)
        act=true; sub=""; x=""
        while [ $# -gt 0 ]; do
          case "$1" in "$MK"__SEMI__ | ';') shift; break ;; '+') if [ "$x" = '{}' ]; then shift; break; fi ;; esac
          sub+=" $1"; x=$1; shift
        done
        execs+=("$sub")
        # commands that may take {} as a folder: rm -r/-R/-d (also -fr, --recursive, --dir, \rm, /bin/rm) and
        # rmdir remove it; mv, git mv and ln move or link it; cp -r/-R/-a copies it. The folders
        # find matches are then targets too, judged as removed, moved or replaced (flag f)
        x=""
        # shellcheck disable=SC2086  # the command's words (globbing is off)
        for rmw in $sub; do
          rmw=${rmw//\\/}; rmw=${rmw##*/}
          case "$rmw" in
            rmdir | mv | ln) rmd=true ;;
            rm | cp | git) x=$rmw ;;
            --recursive | --dir | -[!-]*[rRd]* | -[rRd]*) [ "$x" = rm ] && rmd=true ;;
          esac
          case "$x:$rmw" in cp:--recursive | cp:--archive | cp:-[!-]*[rRa]* | cp:-[rRa]*) rmd=true ;; esac
        done ;;
      -path | -ipath | -wholename | -iwholename | -regex | -iregex | -size | -[acm]time | -[acm]min | -newer* | -perm | -user | -group | \
      -uid | -gid | -maxdepth | -mindepth | -printf | -samefile | -links | -inum | -used | -fstype | -lname | -ilname | -context | -regextype)
        [ $# -gt 0 ] && shift ;;
    esac
  done
  $del || [ ${#execs[@]} -gt 0 ] || return 0
  [ "$and" = 1 ] && [ "$(printf '%s' "$pats" | grep -c .)" = 1 ] && case "$pats" in -name*) pat=${pats#-name }; pat=${pat%$'\n'} ;; esac
  for s in "${starts[@]}"; do
    # ~, ~/…, $HOME/… (when the command can't change HOME) and ~+ (no cd): where they are
    # shellcheck disable=SC2088  # matching the literal words ~ and ~/ that the command carries
    case "$s" in
      '~' | '$HOME' | '${HOME}') $HOME_OK && s=$HOME ;;
      '~/'* | '$HOME/'* | '${HOME}/'*) $HOME_OK && s="${HOME%/}/${s#*/}" ;;
      '~+' | '~+/'*) $after_cd || s="$PWD${s#\~+}" ;;
    esac
    # a start the guard can't place: <start>/<pattern>, judged by its last part (any depth)
    case "$s" in
      *_Q_* | *'$'* | *'`'* | '~'*) unks+=("${s%/}/$pat"); continue ;;
      /*) a=$s ;;
      *) if $after_cd; then unks+=("${s%/}/$pat"); continue; fi; a="$PWD/$s" ;;
    esac
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      if r=$(in_root "$p"); then rels+="${r:-.}"$'\n'; elif contains_root "$p"; then rels+=$'.\n'; fi
    done <<<"$(physpath "$a")"
  done
  rels=$(printf '%s' "$rels" | sort -u)
  if $follow; then
    while IFS= read -r r; do [ -n "$r" ] && out "$ROOT/${r#.}" - f; done <<<"$rels"
    rels=""
  fi
  if [ "$and" = 1 ]; then { $del && [ "$type" != f ]; } || $rmd || [ "$type" = d ] && dirs=1
  else { $del || $rmd; } && dirs=1
  fi
  if [ -n "$rels" ]; then
    kfold "$pats"; pats=$REPLY
    list=$(while IFS= read -r r; do [ "$r" = . ] && printf '.\0' || printf ':(literal)%s\0' "$r"; done <<<"$rels" |
      xargs -0 git -C "$ROOT" ls-files -z -c -o --exclude-standard --full-name -- 2>/dev/null | tr '\0\001\002' '\n??' |
      LC_ALL=C FIND_STARTS=$rels FIND_PATS=$pats awk -v chain="$and" -v type="$type" -v dirs="$dirs" "$FIND_AWK") ||
      echo "${MK}__PFAIL__"
    files=$(sed -n $'s/^F\t//p' <<<"$list"); fdirs=$(sed -n $'s/^D\t//p' <<<"$list")
  else files=""; fdirs=""
  fi
  # find_set: the matched files (through cap_paths) and folders (flag f), as emitted targets on fd 3
  find_set() {
    printf '%s' "$files" | sed '/^$/d' | cap_paths "$ROOT/" false >&3
    if [ -n "$fdirs" ]; then
      if [ "$(wc -l <<<"$fdirs")" -gt 1000 ]; then
        echo "${MK}__ANY__" >&3
        fdirs=$(name_fold "$fdirs" | grep -E '^docs(/work(/[^/]+)?)?$')
      fi
      while IFS= read -r a; do [ -n "$a" ] && printf '%s/%s\t-\tf\n' "$ROOT" "$a" >&3; done <<<"$fdirs"
    fi
  }
  if $del; then
    find_set
    for p in ${unks[@]+"${unks[@]}"}; do out "$p" - f; done
  fi
  for sub in ${execs[@]+"${execs[@]}"}; do
    nested=$(one_part "${sub//\{\}/${MK}__FIND__}" 3>&1)
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      case "$line" in
        "$MK"__FIND__$'\t'*) find_set
           for p in ${unks[@]+"${unks[@]}"}; do printf '%s\t%s\n' "$p" "${line#*$'\t'}"; done ;;
        *"$MK"__FIND__*) printf '%s\n' "${line//"$MK"__FIND__/*}" >&3
           for p in ${unks[@]+"${unks[@]}"}; do printf '%s\n' "${line//"$MK"__FIND__/$p}"; done ;;
        *) printf '%s\n' "$line" >&3 ;;
      esac
    done <<<"$nested"
  done
}
# A target made when the command runs (docs/work/2026-12-12-guard-runtime): it still holds an expansion the
# guard couldn't work out ($f not set in the command, $1, a read or xargs input, $(…) of another command). Its
# last part is the text after the last such expansion: after its last /, or else * and that text (the value
# may hold a /). rt_last TARGET -> REPLY: that last part.
RT_RE='\$\{(#?[A-Za-z_][A-Za-z0-9_]*)\}'
rt_last() {
  local r=${1//"$MK"/}
  while [[ $r =~ $RT_RE ]]; do r=${r/"${BASH_REMATCH[0]}"/\$${BASH_REMATCH[1]#\#}}; done
  case "$r" in *'${'* | *'{'*) REPLY='*'; return ;; esac   # a brace list: its last part may be any of its words
  r=${r##*\$}
  case "$r" in [A-Za-z_]*) r=${r#"${r%%[!A-Za-z0-9_]*}"} ;; *) r=${r#?} ;; esac
  case "$r" in */*) REPLY=${r##*/} ;; *) REPLY="*$r" ;; esac
}
# rt_word TARGET -> REPLY: how the messages show it
rt_word() {
  local r=$1
  while [[ $r =~ \$\{${MK}__CS[0-9]+__\} ]]; do r=${r/"${BASH_REMATCH[0]}"/\$(…)}; done
  r=${r//"\${${MK}__RT__}"/\$…}
  r=${r//"\${${MK}__TILDE__}"/\~…}
  r=${r//"\${${MK}__IN__}"/<the input of xargs, or the \{\} of find -exec>}
  if [[ $r =~ \$\{${MK}__IN_([A-Za-z0-9_]*)__\} ]]; then r=${r//"${BASH_REMATCH[0]}"/<the input of xargs ${BASH_REMATCH[1]}>}; fi
  # ${f} as written: $f, unless a name letter follows
  while [[ $r =~ \$\{([A-Za-z_][A-Za-z0-9_]*)\}([^A-Za-z0-9_]|$) ]]; do r=${r/"\${${BASH_REMATCH[1]}}"/\$${BASH_REMATCH[1]}}; done
  REPLY=$r
}
# rt_outside DIR PART -> 0 if DIR is outside the repository and no name in it starting with PART leads into it
# (a value after such a folder is taken to stay in it: only a .. in it could climb back)
rt_outside() {
  local d r c p
  case "$2" in *[*?[]*) return 1 ;; esac
  d=$(_physdir "$1")
  in_root "$d" >/dev/null && return 1
  contains_root "$d" || return 0
  [ -n "$ROOT_PHYS" ] || root_phys
  case "$ROOT_PHYS" in "${d%/}"/*) r=${ROOT_PHYS#"${d%/}"/} ;; *) return 1 ;; esac
  c=$(name_fold "${r%%/*}"); p=$(name_fold "$2")
  case "$c" in "$p"*) return 1 ;; esac
  return 0
}
# rt_emit TARGET KIND FLAGS: the run-time rule. After an absolute folder outside the repository: allowed (a
# link's place stays, so nothing else is judged through it). Otherwise judged like a relative path after a cd,
# with markers that name the word: __WORKMD_RT__ (its last part could be work.md: refused in every phase),
# __FOLDER_RT__ (a folder removed, moved or replaced that could be ., .., docs, work or an item's), __RESTORE_RT__
# (git checkout/restore of what could hold work items), else __ANY_RT__ (any file: code).
rt_emit() {
  local t=$1 k=$2 fl=$3 first last w hit c
  first=${t%%\$*}
  case "$first" in /*)
    if rt_outside "${first%/*}" "${first##*/}"; then
      case "$fl" in *l*) printf '%s\t%s\t%s\n' "$t" "$k" "$fl" ;; esac
      return 0
    fi ;;
  esac
  rt_last "$t"; last=$(name_fold "$REPLY" | sed -E 's/\{[^}]*\}/*/g')
  rt_word "$t"; w=$REPLY
  case "$k" in g:*)
    hit=false
    case "$last" in *[*?[]* | "" | . | ..) hit=true ;; esac
    # shellcheck disable=SC2254  # $last is a pattern on purpose
    $hit || for c in docs work $ITEM_IDS; do case "$c" in $last) hit=true; break ;; esac; done
    if $hit; then printf '\002__RESTORE_RT__\t%s\t-\n' "$k"; fi ;;
  esac
  case "$fl" in *f*)
    hit=false
    case "$fl" in *w*) hit=true ;; esac
    case "$last" in "" | . | ..) hit=true ;; esac
    # shellcheck disable=SC2254  # $last is a pattern on purpose
    $hit || for c in docs work $ITEM_IDS; do case "$c" in $last) hit=true; break ;; esac; done
    if $hit; then printf '\002__FOLDER_RT__%s\t-\t%s\n' "$w" "$fl"; return; fi ;;
  esac
  # shellcheck disable=SC2254,SC2194  # $last is a pattern on purpose
  case work.md in $last) printf '\002__WORKMD_RT__%s\t-\t%s\n' "$w" "$fl" ;; *) printf '\002__ANY_RT__%s\t-\t%s\n' "$w" "$fl" ;; esac
}
# The paths a patch names (diff --git, ---, +++ outside hunks, rename and copy lines, Index:), STRIP leading parts
# removed (-1: every suffix, for patch without -p). Quoted names (git's "a/\303\251") are decoded.
# shellcheck disable=SC2016  # awk code, not shell
PATCH_AWK='
  function unq(p,   o, i, c, n, v, j) {
    if (substr(p, 1, 1) != "\"") return p
    p = substr(p, 2); sub(/"$/, "", p); o = ""; n = length(p)
    for (i = 1; i <= n; i++) {
      c = substr(p, i, 1)
      if (c != "\\" || i == n) { o = o c; continue }
      c = substr(p, ++i, 1)
      if (c ~ /[0-7]/) { v = 0; for (j = 0; j < 3 && i <= n && substr(p, i, 1) ~ /[0-7]/; j++) v = v * 8 + substr(p, i++, 1); i--; o = o ((v == 1 || v == 2) ? "?" : sprintf("%c", v)) }   # \001, \002 (marks): read as any
      else if (c == "t") o = o "\t"; else if (c == "n") o = o "\n"; else o = o c
    }
    return o
  }
  function pr(p, s,   j, k) {
    if (substr(p, 1, 1) != "\"") sub(/\t.*/, "", p)
    p = unq(p); sub(/[ \t\r]+$/, "", p)
    if (p == "" || p == "/dev/null") return
    if (s < 0) { while (p != "") { print p; k = index(p, "/"); if (!k) break; p = substr(p, k + 1) }; return }
    for (j = 0; j < s; j++) { k = index(p, "/"); if (!k) return; p = substr(p, k + 1) }
    if (p != "") print p
  }
  # inside a hunk (the line counts its @@ header gives), a line starting --- or +++ is a removed or added
  # line, not a file header
  ho > 0 || hn > 0 {
    c = substr($0, 1, 1)
    if (c == " " || c == "") { ho--; hn--; next }
    if (c == "-") { ho--; next }
    if (c == "+") { hn--; next }
    if (c == "\\") next
    ho = 0; hn = 0
  }
  /^@@ -[0-9]+(,[0-9]+)? \+[0-9]+(,[0-9]+)? @@/ {
    split($2, a, ","); ho = (2 in a) ? a[2] + 0 : 1
    split($3, a, ","); hn = (2 in a) ? a[2] + 0 : 1
    next }
  /^diff --git / { r = substr($0, 12)
    if (substr(r, 1, 1) == "\"") { k = index(substr(r, 2), "\" "); if (k) { pr(substr(r, 1, k + 1), st); pr(substr(r, k + 3), st) } }
    else { k = index(r, " b/"); if (k) { pr(substr(r, 1, k - 1), st); pr(substr(r, k + 1), st) } }
    next }
  /^(---|\+\+\+) / { pr(substr($0, 5), st); next }
  /^(rename|copy) (from|to) / { r = $0; sub(/^[a-z]+ [a-z]+ /, "", r); pr(r, 0); pr(r, st); next }
  /^Index: / { pr(substr($0, 8), 0); pr(substr($0, 8), st) }'
# patch_out LABEL STRIP DIR BOTH SOURCE…: the files the patches in SOURCE… (files, mbox folders, or __HD__ for
# this command's heredoc bodies) change, as targets; a source the guard can't read is __PATCH__<LABEL>
patch_out() {
  local label=$1 st=$2 dir=$3 both=$4 f
  shift 4
  case "$st" in -1) ;; '' | *[!0-9]*) st=1 ;; esac
  for f in "$@"; do [ "$f" = "${MK}__UNREAD__" ] && { echo "${MK}__PATCH__$label"; return; }; done
  local body paths
  body=$(for f in "$@"; do
    if [ "$f" = "${MK}__HD__" ]; then
      printf '%s\n' "$cmd" | awk -v RS='\001' -v mode=bodies -v sh="$SPLICE" "$PREP_AWK" || exit 3
    elif [ -d "$f" ]; then find "$f" -type f -exec cat {} + 2>/dev/null
    else cat -- "$f" 2>/dev/null
    fi
  done)
  # a parsing step that fails: read as a patch the guard can't see (refused)
  [ $? = 3 ] && { echo "${MK}__PATCH__$label"; return; }
  paths=$(printf '%s\n' "$body" | LC_ALL=C awk -v st="$st" "$PATCH_AWK") || { echo "${MK}__PATCH__$label"; return; }
  [ -z "$paths" ] || printf '%s\n' "$paths" | cap_paths "${dir:+${dir%/}/}" "$both"
}
REDIR='^(<<<|<<-|<<|<>|<&|<|>>|>&|>\||>)(.*)$'   # a redirect operator, and the rest of its word
# < and > inside arithmetic ($((…)), and ((…)) as a command) are comparisons and shifts, not redirects: they
# become _ for the target parser below. Only arithmetic holding no $( or backtick (where a real redirect could be)
# is changed; the rest stays as written (read as redirects, which can only add targets).
case "$scan" in *'(('*)
  scan=$(printf '%s\n' "$scan" | awk -v RS='\001' '
    function close_of(s, i,   n, k, dp, c, q) {
      n = length(s); dp = 0; q = ""
      for (k = i; k <= n; k++) {
        c = substr(s, k, 1)
        if (q == "\047") { if (c == "\047") q = ""; continue }
        if (c == "\\") { k++; continue }
        if (q == "\"") { if (c == "\"") q = ""; continue }
        if (c == "\047" || c == "\"") { q = c; continue }
        if (c == "(") dp++
        else if (c == ")") { dp--; if (dp == 0) return k }
      }
      return n + 1
    }
    { s = $0; n = length(s); out = ""
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        if (c == "\\") { out = out c substr(s, i + 1, 1); i++; continue }
        a = 0
        if (c == "$" && substr(s, i + 1, 2) == "((") a = i + 1
        else if (c == "(" && substr(s, i + 1, 1) == "(" && (i == 1 || substr(s, i - 1, 1) ~ /[ \t\n;&|]/)) a = i
        if (a) {
          k = close_of(s, a)
          if (k <= n && close_of(s, a + 1) == k - 1) {
            t = substr(s, a, k - a + 1)
            if (!index(t, "$(") && !index(t, "\140")) { gsub(/[<>]/, "_", t); out = out substr(s, i, a - i) t; i = k; continue }
          }
        }
        out = out c
      }
      printf "%s", out }') || pfail arithmetic
  ;;
esac
# Spellings of cd: join backslash-newlines, drop backslashes and empty quotes, then look for the word next
# to anything that isn't part of a name (cd${IFS}x, {cd,x}, ${x:-cd}, cd>/dev/null).
CD_REAL=false
z=$(printf '%s\n' "$scan" | awk '{ if (sub(/\\$/, "")) printf "%s", $0; else print }' \
  | sed -e 's/\\//g' -e "s/''//g" -e 's/""//g') || pfail cd
printf '%s\n' "$z" | grep -Eq '(^|[^A-Za-z0-9_./%])(cd|pushd|popd)([^A-Za-z0-9_./-]|$)|(^|[^A-Za-z0-9_])(env|sudo)[[:space:]]([^;&|]*[[:space:]])?(-[A-Za-z]*[CD]|--chdir)' && CD_REAL=true
# (env -C <dir>, env --chdir, sudo -D <dir> and sudo --chdir change folder too)

# Variables set in the command (docs/work/2026-12-12-guard-runtime). Input: scan, whose text is in regions:
# the command, then each lifted substitution after a __LIFT<n>__ line and each shell string after a __SPL<n>__
# line (each mark starts with MK); a region's place in the command is its token (${__CS<n>__}, __SH<n>__). A
# variable set once, to a plain value, by a definite assignment (at the top of its region: not inside ( ), a
# function body, if, while, until, for or case, not after && or ||, not in a pipeline or in the background,
# not a prefix of a command: f=x cmd) is replaced by that value (it may hold the token of a substitution
# worked out below: tmp=$(mktemp)) in the uses after it: later in its region, or, for one in the command, in
# a region whose token comes after it. A for loop over plain words or globs (for f in docs/*.md a.md) gives its
# variable those words: a simple command using it is repeated once per word (64 copies at most in the whole
# command; past that, the words as a brace list). In a loop's body its variable is that loop's words, even
# when another loop sets it, unless anything in the body may set it too (in any region). A name kept is
# written braced (${HO}), so a value after it can't join onto it. Whenever the guard can't be sure, the
# variable stays as written: a name made at run time (refused, never a hole). A value counts only while every
# simple command before the use is on an allow-list of commands that can't set shell variables (ALLOW: echo,
# printf without -v, cat, cp, git, npm, test, [[ ]], cd, kill, wait without -p …, a program by its path, the
# tool managers nvm, pyenv, rbenv, sdk, direnv and asdf, export and readonly without options, set with only
# -e -E -f -u -v -x -C, -o pipefail|errexit|nounset|xtrace|errtrace|noglob|verbose|noclobber, + forms, -- and
# arguments, shopt without
# expand_aliases, plain assignments, the same after builtin or command), and no command defines a function
# or alias (DIS: any name may then be one; also a zsh anonymous function () { … } and unset -f). A trap is
# safe when its signals are all EXIT or 0, or when its action (read like a -c string) has no assignment, no
# trap and only safe commands (NTP: judged after pass 1). A trap action may run at any time after the trap
# is set, so a variable used there counts only when set once before the trap and nothing after may change
# it (TP0: where the trap stands; no loop words). read, getopts, unset and local set only the names written
# out after them (and REPLY, zsh reply, OPTARG, OPTIND; cd, pushd and popd set PWD, OLDPWD and DIRSTACK):
# those count as setters, and a name not written out (or IFS, or local -n, unset -n) as anything else.
# Anything else (declare, printf -v, zsh print, noglob, alias, ., source, eval, an unknown name), an IFS
# assignment that lasts (alone, or before a special or declaration builtin, also after builtin or command;
# IFS= read is temporary) or a for over IFS makes every variable used after it, in any region on the way
# out, a run-time name. ${f:=…} and its plain shapes make f unknown (KILLS from DEF_AWK, below); any other
# ${…=…}, and arithmetic that may assign, every variable (NOK). In a shell string (-c, env -S, a heredoc fed
# to a shell: CHILD, not a trap action) only values set in that string count: a child shell sees only
# exported variables (kid). A use in a loop (also zsh repeat) counts as standing at its done. A variable
# set twice stays as written too, as does every value with a space (the default IFS would split it).
# DEF_AWK: each ${ in the command as written, to its matching }: one that holds = sets a variable. The plain
# shapes ${f=…}, ${f:=…} and zsh ${f::=…} set f (printed); the operators /, %, # and :- before the = set
# nothing; any other (${(P)…=}, ${!n=}, zsh ${~f::=}, ${=f::=}, ${^f::=}, nesting, ${f:+a=b}): NOK, any variable.
# So is arithmetic that may assign (=, op=, ++, --): ((…)), $((…)), $[…], and an operand of [[ … -eq … ]].
# shellcheck disable=SC2016  # awk code, not shell
DEF_AWK='
  # arith(t): t (arithmetic) may set a variable: =, op=, ++ or -- (not ==, !=, <=, >=)
  function arith(t) { if (t ~ /\+\+|--|<<=|>>=/) return 1; gsub(/[=!<>]=/, "", t); return index(t, "=") > 0 }
  { s = $0; n = length(s); o = ""
    # ((…)), $((…)), $[…], and the operands of [[ … -eq … ]] (arithmetic): one that may set a variable, NOK
    for (i = 1; i < n; i++) {
      c = substr(s, i, 2)
      if (c == "((" || c == "$[") {
        d = 0
        for (j = i; j <= n; j++) { e = substr(s, j, 1); if (e == "(" || e == "[") d++; else if ((e == ")" || e == "]") && --d == 0) break }
        if (arith(substr(s, i, j - i + 1))) { printf "NOK"; exit }
      } else if (c == "[[") {
        j = index(substr(s, i), "]]"); k = split(substr(s, i, j ? j : n), W, /[ \t\n]+/)
        for (j = 2; j < k; j++) if (W[j] ~ /^-(eq|ne|lt|le|gt|ge)$/ && (arith(W[j - 1]) || arith(W[j + 1]))) { printf "NOK"; exit }
      }
    }
    for (i = 1; i < n; i++) {
      if (substr(s, i, 2) != "${") continue
      d = 1
      for (j = i + 2; j <= n && d > 0; j++) { c = substr(s, j, 1); if (c == "{") d++; else if (c == "}") d-- }
      t = substr(s, i + 2, j - i - 3)
      if (!index(t, "=")) continue
      if (t ~ /^[A-Za-z_][A-Za-z0-9_]*(:|::)?=/) { nm = t; sub(/[:=].*/, "", nm); o = o " " nm; continue }
      if (t ~ /^[A-Za-z_][A-Za-z0-9_]*(\[[^]]*\])?(\/|%|#|:-)/) continue
      printf "NOK"; exit
    }
    printf "%s ", o }'
# shellcheck disable=SC2016  # awk code, not shell
VAR_AWK='
  function asg(w, pos, def,   nm, v) {
    nm = w; sub(/\+?=.*/, "", nm); v = substr(w, index(w, "=") + 1)
    C[nm] += def ? 1 : 2; AP[nm] = pos; AR[nm] = RG; APL[nm] = APL[nm] " " pos; DIRTY[RG] = 1
    V[nm] = (substr(w, length(nm) + 1, 1) == "+" || v !~ ("^([A-Za-z0-9_./@:+,*-]|[$][{]\002__(CS[0-9]+|AR)__[}])+$")) ? "" : v
  }
  function words(t, st,   x) {
    NW = 0; x = 1
    while (match(substr(t, x), /[^ \t\n]+/)) { NW++; WD[NW] = substr(t, x + RSTART - 1, RLENGTH); WP[NW] = st + x + RSTART - 2; x += RSTART + RLENGTH - 1 }
  }
  # seg(t, st, def): one simple command at offset st; def: its assignments are definite where it stands
  function seg(t, st, def,   x, y, z, k, kw, nm, v, lit, pre) {
    words(t, st)
    if (!NW) return
    k = 1; kw = 0
    while (k <= NW) {   # leading keywords; a function body (g() { …; }, function g { …; }) counts as compound
      if (WD[k] == "function" && k < NW) { FNH = 1; k += 2; continue }
      if (WD[k] == "time") { k++; if (WD[k] == "-p") k++; continue }
      if (WD[k] == "repeat" && k < NW) {   # zsh repeat N do … done (or repeat N cmd, repeat N { … }: to the end)
        NG++; GA[NG] = WP[k]; GR[NG] = RG; GB[NG] = 0; kw = 1
        if (k + 1 == NW || WD[k + 2] == "do") { LSD++; LSS[LSD] = 0; GS[LSD] = NG; CD++ }
        k += 2; continue
      }
      if (WD[k] !~ /^(do|then|else|elif|if|while|until|!|\{|\}|fi|done|esac)$/) break
      if (WD[k] ~ /^(while|until)$/) { LSD++; LSS[LSD] = 0; NG++; GA[NG] = WP[k]; GR[NG] = RG; GB[NG] = 0; GS[LSD] = NG }
      else if (WD[k] == "done" && LSD > 0) { if (LSS[LSD]) LE[LSS[LSD]] = WP[k]; GB[GS[LSD]] = WP[k]; LSD-- }
      if (WD[k] ~ /^(if|while|until)$/) CD++
      else if (WD[k] ~ /^(fi|done|esac)$/ && CD > 0) { CD--; if (WD[k] == "esac" && CASED > 0) { CASED--; CASEPAT = 0 } }
      else if (WD[k] == "{") { BN++; BF[BN] = FNH; if (FNH) CD++; FNH = 0 }
      else if (WD[k] == "}" && BN > 0) { if (BF[BN] && CD > 0) CD--; BN-- }
      if (WD[k] ~ /^(do|then|else|elif|if|while|until)$/) kw = 1
      k++
    }
    if (kw || CD > 0) def = 0
    if (WD[k] == "case") { CD++; CASED++; CASEPAT = 1; return }
    if ((WD[k] == "for" || WD[k] == "select") && WD[k + 1] ~ /^[A-Za-z_][A-Za-z0-9_]*$/) {
      CD++; nm = WD[k + 1]; C[nm]++; DIRTY[RG] = 1; AP[nm] = WP[k]; AR[nm] = RG; APL[nm] = APL[nm] " " WP[k]; v = ""; lit = (WD[k] == "for" && WD[k + 2] == "in")
      for (x = k + 3; x <= NW; x++) { if (WD[x] == "do") break; if (WD[x] !~ /^[]A-Za-z0-9_.\/@:+=*?[-]+$/) lit = 0; v = v (v == "" ? "" : ",") WD[x] }
      if (!lit || v == "") { C[nm]++; v = "" } else { V[nm] = v; if (index(v, ",")) MW[nm] = 1 }
      # the loop, for the uses in its body (do … done): LN name, LV words, LB where the body starts, LE its done
      NL++; LN[NL] = nm; LV[NL] = v; LR[NL] = RG; LB[NL] = WP[NW] + length(WD[NW]); LE[NL] = 0; LSD++; LSS[LSD] = NL
      NG++; GA[NG] = WP[k]; GR[NG] = RG; GB[NG] = 0; GS[LSD] = NG
      if (nm == "IFS") { NALL++; ALLP[NALL] = st + length(t) }
      return
    }
    for (x = k; x <= NW && WD[x] ~ /^[A-Za-z_][A-Za-z0-9_]*\+?=/; x++) ;
    for (y = x; y <= NW; y++) { ND[y] = WD[y]; gsub(/[\\"\047]/, "", ND[y]) }   # as the shell reads it: \read, "read"
    z = x   # after builtin and command (not command -v)
    while (z < NW && ND[z] ~ /^(command|builtin)$/ && ND[z + 1] !~ /^-[A-Za-z]*[vV]/) { z++; while (z < NW && ND[z] ~ /^-/) z++ }
    pre = (x <= NW && ND[z] !~ /^(export|readonly)$/)   # f=x cmd: only for cmd
    for (y = k; y < x; y++) asg(WD[y], WP[y], def && !pre)
    # export f\=x, f""=x: as the shell reads it; a masked value (_Q_) is not known
    if (ND[z] ~ /^(export|readonly)$/) for (y = z + 1; y <= NW; y++) if (ND[y] ~ /^[A-Za-z_][A-Za-z0-9_]*\+?=/) asg(index(WD[y], "_Q_") ? substr(ND[y], 1, index(ND[y], "=")) "\047" : ND[y], WP[y], def)
    # a command that may set a variable: every variable used after it is unknown (ALLP: where it ends)
    y = safe(t, k, x)
    if (y == 2) { NTP++; TPID[NTP] = TPI; TPP[NTP] = st + length(t) }   # a trap: safe if its action is (below)
    else if (!y) { NALL++; ALLP[NALL] = st + length(t) }
  }
  # safe(t, k, x): the simple command t (assignments from word k, its name at word x) can set no variable but
  # the plain assignments it makes: no IFS=, no ${name=…} or ${name:=…}, and its name on the allow-list
  function safe(t, k, x,   y, pif) {
    # IFS= before a command is temporary (not before a special builtin, or with nothing after it)
    for (y = k; y <= NW; y++) if (WD[y] ~ /^IFS\+?=/) { if (y >= x) return 0; pif = 1 }
    while (x <= NW && ND[x] ~ /^([0-9]*(<|>)|&>)/) x += (ND[x] ~ /^([0-9]*(<<<|<>|<&|<|>>|>&|>\||>)|&>>?)$/) ? 2 : 1   # done < file
    if (pif) {   # not before a special or declaration builtin, also after builtin or command
      if (x > NW || DIS) return 0
      for (y = x; y <= NW; y++) {
        if (ND[y] ~ /^(:|\.|eval|export|readonly|set|shift|trap|unset|exit|return|break|continue|source|times|builtin|local|typeset|declare|integer|float)$/) return 0
        if (ND[y] != "command") break
        while (y < NW && ND[y + 1] ~ /^-/) y++
      }
    }
    if (x > NW) return 1
    if (DIS) return 0   # the command defines a function or an alias: any name may be one
    while (x < NW && ND[x] ~ /^(command|builtin)$/ && ND[x + 1] !~ /^-[A-Za-z]*[vV]/) { x++; while (x < NW && ND[x] ~ /^-/) x++ }
    if (ND[x] ~ /\// && ND[x] !~ /^[A-Za-z_][A-Za-z0-9_]*\[/) return 1   # a program by its path (not f[0]=…)
    if (ND[x] ~ /^(export|readonly)$/) { for (y = x + 1; y <= NW; y++) if (ND[y] ~ /^-/) return 0; return 1 }
    if (ND[x] == "wait") { for (y = x + 1; y <= NW && ND[y] ~ /^-/; y++) if (ND[y] ~ /^-[A-Za-z]*p/) return 0; return 1 }   # wait -p NAME
    if (ND[x] == "printf") { for (y = x + 1; y <= NW && ND[y] ~ /^-/ && ND[y] != "--"; y++) if (ND[y] ~ /^-[A-Za-z]*v/) return 0; return 1 }
    if (ND[x] == "set") {   # only -e -E -f -u -v -x -C, -o pipefail|errexit|nounset|xtrace|errtrace|noglob|verbose|noclobber, + forms, --, arguments
      for (y = x + 1; y <= NW; y++) {
        if (ND[y] == "--") return 1
        if (ND[y] ~ /^[-+][eEfuvxC]*o$/) { if (ND[++y] !~ /^(pipefail|errexit|nounset|xtrace|errtrace|noglob|verbose|noclobber)$/) return 0; continue }
        if (ND[y] ~ /^[-+]/ && ND[y] !~ /^[-+][eEfuvxC]+$/) return 0
      }
      return 1
    }
    if (ND[x] == "shopt") { for (y = x + 1; y <= NW; y++) if (index(ND[y], "expand_aliases")) return 0; return 1 }
    if (ND[x] ~ /^(cd|pushd|popd)$/) { mark("PWD", WP[x]); mark("OLDPWD", WP[x]); mark("DIRSTACK", WP[x]); return 1 }
    if (ND[x] == "trap") {   # safe when it only sets what runs at exit: trap [--] ACTION EXIT|0 …
      DIRTY[RG] = 1   # a trap inside a trap action: that action is not safe
      y = x + 1; if (ND[y] == "--") y++
      if (y > NW || ND[y] ~ /^-[lp]+$/ || ND[y] == "-") return 1
      TPI = (ND[y] ~ "^\002__SH[0-9]+__$") ? ND[y] : ""; gsub(/[^0-9]/, "", TPI)
      if (++y > NW) return 0
      for (; y <= NW; y++) if (toupper(ND[y]) !~ /^((SIG)?EXIT|0)$/) return TPI != "" ? 2 : 0
      return 1
    }
    if (ND[x] ~ /^(read|getopts|unset|local)$/) return names(x)
    return ND[x] ~ ALLOW
  }
  function mark(nm, pos) { C[nm] += 2; APL[nm] = APL[nm] " " pos; DIRTY[RG] = 1; if (nm == "IFS") MIFS = 1 }
  # names(x): read, getopts, unset or local at word x sets only the names it is given (and REPLY, OPTARG,
  # OPTIND): mark them; 0 if a name is not written out (or is IFS), or unset -n
  function names(x,   y, w, nv, dd, i, c, op, no) {
    op = ND[x]; MIFS = 0; nv = 0; dd = 0; no = 0
    if (op == "read") { mark("REPLY", WP[x]); mark("reply", WP[x]) }   # zsh read -A, -c, -l: reply
    if (op == "getopts") { mark("OPTARG", WP[x]); mark("OPTIND", WP[x]) }
    for (y = x + 1; y <= NW; y++) {
      w = ND[y]
      if (substr(w, 1, 1) == "\002") continue   # a mark (heredoc, here-string)
      if (w ~ /^([0-9]*(<|>)|&>)/) { if (w ~ /^([0-9]*(<<<|<>|<&|<|>>|>&|>\||>)|&>>?)$/) y++; continue }   # a redirect
      if (nv) { nv = 0; if (w ~ /[$\140]/) return 0; if (op == "read" && w ~ /^[A-Za-z_][A-Za-z0-9_]*$/) mark(w, WP[y]); continue }
      if (!dd && w == "--") { dd = 1; continue }
      if (!dd && w ~ /^[-+]/) {
        if (op == "unset" && w ~ /n/) return 0
        if (op == "local" && w ~ /n/) return 0
        if (op != "read") continue
        for (i = 2; i <= length(w); i++) {   # value options: -p -d -u -t -n -N -i, and -a NAME
          c = substr(w, i, 1)
          if (index("pdutnNia", c)) { if (i == length(w)) nv = 1; else if (c == "a") { if (substr(w, i + 1) !~ /^[A-Za-z_][A-Za-z0-9_]*$/) return 0; mark(substr(w, i + 1), WP[y]) }; break }
        }
        continue
      }
      if (op == "getopts" && ++no == 1) continue   # its option string
      if (index(WD[y], "_Q_")) return 0
      if (op == "read") sub(/\?.*/, "", w)   # zsh read name?prompt
      if (op == "unset") sub(/\[.*\]$/, "", w)
      if (op == "local") sub(/\+?=.*/, "", w)
      if (w !~ /^[A-Za-z_][A-Za-z0-9_]*$/) return 0
      mark(w, WP[y])
      if (op == "getopts") break   # its name; what follows are the words it reads
    }
    return !MIFS
  }
  # walk(r, pass): the simple commands of region r; pass 1 reads assignments, pass 2 writes the text
  function walk(r, pass,   a, b, p, c, st, sep, L2, def, prev, t, q, x, dp) {
    a = RA[r]; b = RB[r]; RG = r; PD = 0; CD = 0; BN = 0; FNH = 0; LSD = 0; CASED = 0; CASEPAT = 0; DBL = 0; prev = ";"; st = a
    for (p = a; p <= b + 1; p++) {
      c = (p <= b) ? substr(s, p, 1) : ""
      if (p <= b && c !~ /[;&|()\n]/) continue
      if (c == "&" && (substr(s, p + 1, 1) == ">" || substr(s, p - 1, 1) ~ /[<>]/)) continue
      if (c == "|" && substr(s, p - 1, 1) == ">") continue
      sep = c; L2 = 1
      if ((c == "&" || c == "|" || c == ";") && p < b && substr(s, p + 1, 1) == c) { sep = c c; L2 = 2 }
      t = substr(s, st, p - st)
      if (pass == 1) {
        if (prev == ";;" && CASED > 0) CASEPAT = 1
        # (( … )): arithmetic, no command; not ((a); b) (subshells: the inner ( closes with no ) next to it)
        if (c == "(" && substr(s, p + 1, 1) == "(" && t ~ /^[ \t\n]*$/) {
          dp = 0; x = 0
          for (q = p; q <= b; q++) { c = substr(s, q, 1); if (c == "(") dp++; else if (c == ")" && --dp == 1) { x = (substr(s, q + 1, 1) == ")"); q++; break } }
          if (x) { p = q; st = p + 1; prev = ")"; continue }
          c = "("
        }
        if (CASEPAT && (sep == "|" || sep == ")")) { if (sep == ")") CASEPAT = 0 }   # a case pattern
        else if (DBL) { if (index(t, "]]")) DBL = 0 }   # inside [[ … ]]
        else {
          if (t ~ /^[ \t\n]*\[\[/ && !index(t, "]]")) DBL = 1
          def = (PD == 0 && (prev == ";" || prev == ";;" || prev == "\n" || prev == ")") && sep != "|" && sep != "&")
          seg(t, st, def)
        }
      } else O = O subst(t, st) (p <= b ? substr(s, p, L2) : "")
      if (c == "(" && pass == 1 && substr(s, p + 1, 8) ~ /^[ \t]*\)/) FNH = 1   # g(): a function follows
      if (c == "(") PD++
      else if (c == ")" && PD > 0) PD--
      prev = sep; st = p + L2; p += L2 - 1
    }
  }
  function region(p,   r) { for (r = NRG; r > 0; r--) if (p >= RA[r]) return r; return 0 }
  # origin(p): where the text at p stands in the command (-1: unknown)
  function origin(p, dep,   r) {
    r = region(p)
    if (r == 0) return p
    if (TK[r] <= 0 || dep > 20) return -1
    return origin(TK[r], dep + 1)
  }
  function ok(nm, p) {
    if (!(nm in R) || substr(s, p - 1, 1) == "\\") return 0
    if (touched(p, AP[nm], AR[nm], "")) return 0
    return TPOS > AP[nm]
  }
  # touched(p, a, ra, nm): a command that may set variables runs before the use at p (anywhere before it, on
  # the way from p up through the regions that hold it), or, with nm, a setter of nm (an assignment, a loop)
  # runs between position a of region ra and p. A use inside a loop counts as standing where the loop ends, as
  # a later round of it runs what follows the use. TPOS: where the use stands in region ra. Unsure: 1
  function touched(p, a, ra, nm,   cur, end, r, P, k, i, x, got) {
    k = (nm != "") ? split(APL[nm], P, " ") : 0
    cur = p; got = 0
    while (1) {
      r = region(cur); end = cur
      for (i = 1; i <= NG; i++) if (GR[i] == r && GA[i] < cur && (GB[i] == 0 || GB[i] > cur) && (got || r != ra || GA[i] > a)) end = (GB[i] == 0) ? RB[r] + 1 : (GB[i] > end ? GB[i] : end)
      if (!got) for (i = 1; i <= k; i++) { x = P[i] + 0; if (region(x) == r && x < end && (r != ra || x > a)) return 1 }
      for (i = 1; i <= NALL; i++) { x = ALLP[i]; if (region(x) == r && x < end) return 1 }
      if (r == ra && !got) { TPOS = cur; got = 1 }
      if (r == 0) return !got
      if (TK[r] <= 0) return 1
      cur = TK[r]
    }
  }
  # valof(nm, p): the value of $nm used at p, or "" (VK: its key; VM: the words of a loop). In the body of a for loop over plain words
  # that sets nm and nothing else sets it in that body: the loop words (the innermost such loop); else the
  # value set once in the command (ok)
  # kid(r0, p): a shell string (-c, env -S, a heredoc fed to a shell: CHILD) lies between the use at p and
  # region r0 where the value is set: a child shell sees only exported variables, so the value is not known
  function kid(r0, p,   q, seen) {
    seen = " "
    for (q = region(p); q > 0; q = region(TK[q])) { seen = seen q " "; if (CHILD[q] && !index(seen, " " r0 " ")) return 1 }
    return 0
  }
  function valof(nm, p,   q, k, b) {
    if (NOK || (nm in KILL) || substr(s, p - 1, 1) == "\\") return ""
    # a trap action may run at any time after the trap is set (a signal, exit, set -e): only a value set once
    # before the trap, that nothing after it may change, counts there (no loop words)
    b = 0
    for (q = region(p); q > 0; q = region(TK[q])) if (TRAPR[q]) { b = 1; if (!(nm in R) || AR[nm] != region(TP0[q]) || AP[nm] >= TP0[q]) return "" }
    if (b) { if (!kid(AR[nm], p) && ok(nm, p)) { VK = nm; MV[VK] = R[nm]; VM = (nm in MW); return R[nm] }; return "" }
    for (k = 1; k <= NL; k++) {
      if (LN[k] != nm || LV[k] == "" || kid(LR[k], p) || touched(p, LB[k], LR[k], nm)) continue
      q = TPOS
      if (q > LB[k] && (LE[k] == 0 || q < LE[k]) && (b == 0 || LB[k] > LB[b])) b = k
    }
    if (b) { VK = nm "_" b; MV[VK] = LV[b]; VM = index(LV[b], ",") > 0; return LV[b] }
    if ((nm in R) && kid(AR[nm], p)) return ""
    if (ok(nm, p)) { VK = nm; MV[VK] = R[nm]; VM = (nm in MW); return R[nm] }
    return ""
  }
  # subst(t, st): t with the uses replaced; a loop variable of several words is marked \005key\006 first,
  # then the command is repeated once per word
  function subst(t, st,   o, i, k, p, r, nm, L, mw, kp, v) {
    o = ""; i = 1; mw = 0
    while ((k = index(substr(t, i), "$")) > 0) {
      p = i + k - 1; o = o substr(t, i, p - i); r = substr(t, p + 1)
      if (match(r, /^\{[A-Za-z_][A-Za-z0-9_]*\}/)) { nm = substr(r, 2, RLENGTH - 2); L = RLENGTH }
      else if (match(r, /^[A-Za-z_][A-Za-z0-9_]*/)) { nm = substr(r, 1, RLENGTH); L = RLENGTH }
      else { o = o "$"; i = p + 1; continue }
      v = valof(nm, st + p - 1)
      if (v == "") o = o "${" nm "}"   # braced, so a value after it cannot glue onto the name
      else if (VM) { o = o "\005" VK "\006"; mw = 1 }
      else o = o v
      i = p + 1 + L
    }
    o = o substr(t, i)
    if (mw) {   # the leading keywords (do, then …) once, then the copies; one budget for the whole command
      kp = match(o, /^[ \t\n]*((do|then|else|elif|!|\{|time)[ \t\n]+)*/) ? substr(o, 1, RLENGTH) : ""
      NCP = 1; o = kp copies(substr(o, length(kp) + 1)); BUD -= NCP
    }
    return o
  }
  function copies(t,   k, e, nm, n, A, j, r, x) {
    k = index(t, "\005"); if (!k) return t
    e = index(t, "\006"); nm = substr(t, k + 1, e - k - 1)
    n = split(MV[nm], A, ",")
    # past the budget: the words as a brace list (judged by its words; they hold no , { or })
    if (NCP * n > BUD) { x = t; gsub("\005" nm "\006", "{" MV[nm] "}", x); return copies(x) }
    NCP *= n; r = ""
    for (j = 1; j <= n; j++) { x = t; gsub("\005" nm "\006", A[j], x); r = r (j > 1 ? ";" : "") copies(x) }
    return r
  }
  { s = $0; n = length(s); NRG = 0; RA[0] = 1; p = 1; BUD = 64
    # commands that can set no shell variable (but plain assignments), unless the command defines a function
    # or alias (DIS): any name could then be one
    ALLOW = "^(echo|printf|cat|cp|mv|mkdir|rm|rmdir|touch|ln|sed|grep|rg|git|ls|find|npm|npx|node|python|python3|make|test|[[]|[[][[]|:|true|false|cd|pushd|popd|set|shift|exit|return|break|continue|sleep|kill|wait|tee|head|tail|wc|sort|uniq|cut|tr|awk|jq|diff|chmod|mktemp|pwd|date|basename|dirname|env|nohup|nice|timeout|xargs|sudo|stdbuf|curl|yarn|pnpm|pip|pip3|pytest|go|cargo|docker|nvm|pyenv|rbenv|sdk|direnv|asdf)$"
    DIS = (s ~ /\([ \t]*\)/ || s ~ /(^|[^A-Za-z0-9_])(function|alias)[ \t]/ || s ~ /(^|[^A-Za-z0-9_])unset[ \t]+-[A-Za-z]*f/)
    gsub("\005", "_", s); gsub("\006", "_", s)
    while (p <= n) {   # the marker lines
      e = index(substr(s, p), "\n"); L = e ? e - 1 : n - p + 1; ln = substr(s, p, L)
      if (ln ~ "^\002__(SPL|LIFT)[0-9]+C?__$") {
        RB[NRG] = p - 2; NRG++; RA[NRG] = p + L + 1; id = ln; gsub(/[^0-9]/, "", id)
        TK[NRG] = (index(ln, "\002__SPL") == 1) ? index(s, "\002__SH" id "__") : index(s, "${\002__CS" id "__}")
        if (index(ln, "\002__SPL") == 1) { SPLR[id] = NRG; CHILD[NRG] = (ln ~ /C__$/) }
      }
      p += L + 1
    }
    RB[NRG] = n
    for (r = 1; r <= NRG; r++) if (TK[r] > 0 && substr(s, 1, TK[r] - 1) ~ /(^|[^A-Za-z0-9_])[\\"\047]*trap["\047]*[ \t]+(--[ \t]+)?$/) { x = region(TK[r]); TP0[r] = TK[r]; TK[r] = RB[x] + 1; TRAPR[r] = 1 }
    # KILLS (DEF_AWK): the names ${f:=…} sets, or NOK: any variable
    if (KILLS == "NOK") NOK = 1
    else { k = split(KILLS, A, " "); for (i = 1; i <= k; i++) KILL[A[i]] = 1 }
    for (r = 0; r <= NRG; r++) walk(r, 1)
    # a trap on other signals: safe when its action has no assignment and only safe commands
    for (k = 1; k <= NTP; k++) {
      r = SPLR[TPID[k]]; e = DIRTY[r]
      for (i = 1; i <= NALL; i++) if (region(ALLP[i]) == r) e = 1
      if (e) { NALL++; ALLP[NALL] = TPP[k] }
    }
    if (!NOK) for (nm in C) if (C[nm] == 1 && V[nm] != "" && !(nm in KILL)) R[nm] = V[nm]
    O = ""
    for (r = 0; r <= NRG; r++) {
      walk(r, 2)
      if (r < NRG) O = O substr(s, RB[r] + 1, RA[r + 1] - RB[r] - 1)
    }
    printf "%s", O }'
# Values the guard works out itself (docs/work/2026-12-12-guard-runtime), so a target made from them is judged
# where it really is. First the variables set in the command (VAR_AWK, above). Then: $(mktemp …) is a new name
# in the temp folder; $TMPDIR the hook's (when it is absolute and the command doesn't name TMPDIR otherwise);
# $PWD, $(pwd) and $(git rev-parse --show-toplevel) the folder the command runs in and the repository (when it
# has no cd or cd-like word and doesn't name PWD otherwise; the hook's environment and folder are the shell's,
# as for relative paths and HOME); a value that can't hold a / ($$, $RANDOM, ${#x}, $((…)), $(date +FMT),
# $(basename …)) is * inside one path part.
resolve_known() {
  local kv id v val sx=() ok_tmp=false tbase=/tmp ok_pwd=false x re
  case "$scan" in *'$'*) ;; *) return 0 ;; esac
  # (each check below runs only when the command uses what it decides: the common case stays in-process)
  case "$scan $CSK" in *TMPDIR* | *=TMP*)
    case "${TMPDIR:-/tmp}" in /*)
      x=${cmd//'${TMPDIR}'/}; x=${x//'$TMPDIR'/}; re='(^|[^A-Za-z0-9_])TMPDIR([^A-Za-z0-9_]|$)'
      [[ $x =~ $re ]] || ok_tmp=true ;;
    esac
    tbase=${TMPDIR:-/tmp}; while [ "$tbase" != / ] && [ "${tbase%/}" != "$tbase" ]; do tbase=${tbase%/}; done
    case "$tbase" in *[!A-Za-z0-9_./@:+,-]*) ok_tmp=false ;; esac ;;
  esac
  if ! $CD_REAL && ! $CDLIKE; then
    case "$scan $CSK" in *PWD* | *=TOP*)
      case "$PWD" in *[!A-Za-z0-9_./@:+,-]*) ;; *)
        x=${cmd//'${PWD}'/}; x=${x//'$PWD'/}; re='(^|[^A-Za-z0-9_])PWD([^A-Za-z0-9_]|$)'
        [[ $x =~ $re ]] || ok_pwd=true ;;
      esac
      case "$ROOT" in *[!A-Za-z0-9_./@:+,-]*) ok_pwd=false ;; esac ;;
    esac
  fi
  for kv in $CSK; do
    id=${kv%%=*}; v=${kv#*=}; val=""
    case "$v" in
      TMP) $ok_tmp && val=$tbase/tmp.oomm-mktemp ;;
      VAL:*) val=${v#VAL:} ;;
      PART) val='*' ;;
      FD) val=/dev/fd/63 ;;
      PWD) $ok_pwd && val=$PWD ;;
      TOP) $ok_pwd && val=$ROOT ;;
    esac
    [ -n "$val" ] && sx+=(-e "s#\\\$\\{${MK}__CS${id}__\\}#$val#g")
  done
  sx+=(-e 's/\$\{(RANDOM|SECONDS|EPOCHSECONDS|EPOCHREALTIME|BASHPID|PPID|UID|EUID|LINENO|#[A-Za-z_][A-Za-z0-9_]*)\}/*/g' -e "s/\\\$\\{${MK}__AR__\\}/*/g"
       -e 's/\$(RANDOM|SECONDS|EPOCHSECONDS|EPOCHREALTIME|BASHPID|PPID|UID|EUID|LINENO)([^A-Za-z0-9_]|$)/*\2/g' -e 's/\$[$!?#-]/*/g')
  $ok_tmp && sx+=(-e "s#\\\$\\{TMPDIR\\}#$tbase#g" -e "s#\\\$TMPDIR([^A-Za-z0-9_]|\$)#$tbase\\1#g")
  $ok_pwd && sx+=(-e "s#\\\$\\{PWD\\}#$PWD#g" -e "s#\\\$PWD([^A-Za-z0-9_]|\$)#$PWD\\1#g")
  re='[A-Za-z0-9_]=|(^|[^A-Za-z0-9_])(for|read|getopts|mapfile|readarray|select|printf)[[:space:]]'
  if [[ $scan =~ $re ]]; then
    # ${…=…} in the command as written (quoted text the guard masks too): the names it sets, or NOK
    x=$(printf '%s' "$cmd" | awk -v RS='\001' "$DEF_AWK") || pfail default
    scan=$(printf '%s' "$scan" | awk -v RS='\001' -v KILLS="$x" "$VAR_AWK") || pfail variable
  fi
  re='[$][{]?(RANDOM|SECONDS|EPOCH|BASHPID|PPID|UID|EUID|LINENO|TMPDIR|PWD|#)|[$][$!?#-]|[$][{]'"$MK"'__(AR|CS)'
  if [[ $scan =~ $re ]]; then scan=$(printf '%s\n' "$scan" | sed -E "${sx[@]}") || pfail value; fi
  return 0
}
resolve_known
# rm_pattern PATTERN RFL -> REPLY (the target) and PK (its kind): a git rm pattern. Git's * crosses /, and -r
# (RFL f) removes the folders a pattern matches, so the whole pattern is matched (any letter case, a brace
# list read as *) against each item's docs/work/<id>/work.md (a generic id too) and, with -r, against docs,
# docs/work and docs/work/<id>; where the folder it is relative to is unknown (after a cd, git -C the guard
# can't read, --git-dir, --work-tree), against every tail of those. None matches: p (it can't name a work.md).
# One matches: the repository folder (refused: it holds work items) or, where the folder is unknown,
# __WORKMD_CD__ / __FOLDER_CD__. .. in the pattern, or a folder the guard can't place, counts as a match.
rm_pattern() {
  local pat unk=false pre="" c id hit=false fhit=false cands="" fcands=""
  { $after_cd || $gacd; } && unk=true
  pat=${1//\\/}; pat=${pat//"''"/}; pat=${pat//'""'/}
  case "$pat" in /*) case "$pat" in "$ROOT"/*) pat=${pat#"$ROOT"/}; unk=false ;; *) hit=true ;; esac ;; esac
  if ! $unk && ! $hit; then   # relative to the folder the command runs in, then to git -C's
    case "$1" in /*) ;; *)
      case "$gdir" in
        "$ROOT") ;;
        "$ROOT"/*) pre=${gdir#"$ROOT"/}/ ;;
        /*) hit=true ;;
        *) [ -z "$gdir" ] || pre=$gdir/
           if ! [ "$PWD" -ef "$ROOT" ]; then
             case "$PWD" in "$ROOT"/*) pre=${PWD#"$ROOT"/}/$pre ;; *) hit=true ;; esac
           fi ;;
      esac
      pat=$pre$pat ;;
    esac
  fi
  while :; do case "$pat" in ./*) pat=${pat#./} ;; */./*) pat=${pat/\/.\//\/} ;; *) break ;; esac; done
  pat=${pat%/}
  case "/$pat/" in */../*) hit=true ;; esac
  pat=$(name_fold "$pat" | sed -E 's/\{[^}]*\}/*/g')
  for id in $ITEM_IDS x; do
    $unk && { cands+=" work.md $id/work.md work/$id/work.md"; fcands+=" $id work/$id"; }
    cands+=" docs/work/$id/work.md"; fcands+=" docs/work/$id"
  done
  fcands+=" docs/work docs"; $unk && fcands+=" work"
  if ! $hit; then
    # shellcheck disable=SC2254  # $pat is a pattern on purpose
    for c in $cands; do case "$c" in $pat) hit=true; break ;; esac; done
  fi
  if ! $hit && [ "$2" = f ]; then
    # shellcheck disable=SC2254  # $pat is a pattern on purpose
    for c in $fcands; do case "$c" in $pat) hit=true; fhit=true; break ;; esac; done
  fi
  PK=-
  if ! $hit; then
    if $after_cd; then REPLY=$1; else REPLY=$ROOT; PK=p; fi
  elif $unk; then
    if $fhit; then REPLY=${MK}__FOLDER_CD__${1##*/}; else REPLY=${MK}__WORKMD_CD__; fi
  else REPLY=$ROOT
  fi
}
list_targets() {
  local after_cd=$CD_REAL w
  $CDLIKE && after_cd=true
  # the ids of the work items (folder names the shell may not remove, move or replace after a cd; names a
  # git rm pattern may match), when a cd or git is in the command
  ITEM_IDS=""
  if $after_cd || case "$scan" in *git* | *GIT_* | *'$'*) true ;; *) false ;; esac; then
    kfold "$(for w in "$ROOT"/docs/work/*/work.md; do [ -f "$w" ] && { w=${w%/*}; printf '%s\n' "${w##*/}"; }; done | tr '[:upper:]' '[:lower:]')"
    ITEM_IDS=$REPLY
  fi
  # find's \; \( \) (written \; ';' or ";") stay words: the split below would cut the command there
  local parts
  parts=$(printf '%s\n' "$scan" | sed -e "s/\\\\;/ ${MK}__SEMI__ /g" -e "s/\\\\(/ ${MK}__LP__ /g" -e "s/\\\\)/ ${MK}__RP__ /g" | tr ';&|()' '\n\n\n\n\n') ||
    { echo "${MK}__PFAIL__"; return; }
  printf '%s\n' "$parts" |
    while IFS= read -r part; do
      case "$part" in "$MK"__LIFT*__ | "$MK"__SPL*__) continue ;; esac   # the region marks (VAR_AWK)
      one_part "$part"
    done | grep -vE '^(/dev/|&|$)' | sort -u
}
# one_part PART: the targets of one simple command, emitted (find -exec runs it again for its command; lines
# written to fd 3 are already emitted)
one_part() {
  local part=$1 IN bv bo bc bt
  {
    set -f   # never expand globs in the command being parsed (this runs in a subshell)
    # shellcheck disable=SC2086  # split into words on purpose
    set -- $part
    # Redirect words aren't operands (cp x docs/y.md 2>/dev/null copies to docs/y.md): a word that is or
    # starts a redirect is dropped, and an operator standing alone takes the next word with it. Their
    # targets are read from the text below. A < file input is kept: patch and git apply may read it.
    infile=""; ops=(); skipr=""
    for a in "$@"; do
      if [ -n "$skipr" ]; then
        case "$skipr" in '<') infile=$a ;; '<<' | '<<-') infile=${MK}__HEREDOC__ ;; '<<<') infile=${MK}__HERESTR__ ;; esac
        skipr=""; continue
      fi
      case "$a" in
        *[\<\>]*)
          pre_r=${a%%[<>]*}; rest=${a#"$pre_r"}; pre_r=${pre_r%&}
          case "$pre_r" in *[!0-9]*) ops+=("$pre_r") ;; esac
          if [[ $rest =~ $REDIR ]]; then
            if [ -z "${BASH_REMATCH[2]}" ]; then skipr=${BASH_REMATCH[1]}
            else case "${BASH_REMATCH[1]}" in '<') infile=${BASH_REMATCH[2]} ;; '<<' | '<<-') infile=${MK}__HEREDOC__ ;; '<<<') infile=${MK}__HERESTR__ ;; esac
            fi
          fi
          continue ;;
      esac
      ops+=("$a")
    done
    set -- ${ops[@]+"${ops[@]}"}
    # wrappers and shell keywords before the command (then sed -i …, do rm …, time cp …), with the wrappers'
    # options (nice -n 5, timeout 5, sudo -u x, sudo --user x, env -i, command -p, time -p, stdbuf -oL, exec -a
    # x; the same list as WRAP_AWK), also named by a path (/usr/bin/env) or spelled \nohup. command -v/-V runs
    # nothing; GNU time -o <file> (--output) writes <file>. xargs runs the rest
    # (default echo) with its input, which the guard can't know: ${__IN_<verb>__} (with -I R, -i or --replace
    # in place of R, else as the last operand), judged as a name made when the command runs.
    genv=false; xin=false; xr=""; wt=""
    while [ $# -gt 0 ]; do
      # the name the shell reads (\nohup, "env"), and a wrapper program named by its path (/usr/bin/env);
      # command, builtin and exec are builtins: only their plain names
      wn=${1//\\/}; wn=${wn//\'/}; wn=${wn//\"/}
      case "$wn" in */*) case "${wn##*/}" in command | builtin | exec) ;; *) wn=${wn##*/} ;; esac ;; esac
      case "$1" in GIT_DIR=* | GIT_WORK_TREE=* | *=*) wn=$1 ;; esac
      case "$wn" in
        GIT_DIR=* | GIT_WORK_TREE=*) genv=true; shift ;;
        *=* | builtin | nohup | if | then | else | elif | do | while | until | "{" | "!") shift ;;
        sudo | doas | nice | timeout | gtimeout | stdbuf | env | command | exec | time | xargs)
          shift
          [ "$wn" = xargs ] && { xin=true; xr=""; }
          while [ $# -gt 0 ]; do
            case "$wn:$1" in
              *:--) shift; break ;;
              time:--output) wt+="${2:-}"$'\n'; shift; [ $# -gt 0 ] && shift ;;
              *:--user | *:--group | *:--signal | *:--kill-after | *:--adjustment | *:--input | *:--output | *:--error | \
              *:--unset | *:--chdir | *:--chroot | *:--split-string | *:--format | *:--max-args | *:--max-procs | *:--max-chars | *:--delimiter | *:--arg-file)
                shift; [ $# -gt 0 ] && shift ;;
              xargs:-[nLPsdEa])
                shift; [ $# -gt 0 ] && shift ;;
              time:-o) wt+="${2:-}"$'\n'; shift; [ $# -gt 0 ] && shift ;;
              time:--output=*) wt+="${1#*=}"$'\n'; shift ;;
              xargs:-I) xr=${2:-}; shift; [ $# -gt 0 ] && shift ;;
              xargs:-I?*) xr=${1#-I}; shift ;;
              xargs:-i) xr='{}'; shift ;;
              xargs:-i?*) xr=${1#-i}; shift ;;
              xargs:--replace) xr='{}'; shift ;;
              xargs:--replace=*) xr=${1#*=}; shift ;;
              command:-*[vV]*) set --; break ;;
              *:-[!-]*)   # a bundle (-iu X, -nu root, -vs KILL): see vl in WRAP_AWK
                case "$wn" in
                  nice) bv=n ;; timeout | gtimeout) bv=ks ;; stdbuf) bv=ioe ;; sudo) bv=ughpCrtUTDR ;; doas) bv=uC ;;
                  env) bv=uPCS ;; exec) bv=a ;; time) bv=of ;; *) bv="" ;;
                esac
                bo=${1#-}; bt=false
                while [ -n "$bo" ]; do
                  bc=${bo%"${bo#?}"}; bo=${bo#?}
                  case "$bv" in *"$bc"*) [ -n "$bo" ] || bt=true; break ;; esac
                done
                shift
                if $bt; then
                  [ "$wn:$bc" = time:o ] && wt+="${1:-}"$'\n'
                  [ $# -gt 0 ] && shift
                elif [ "$wn:$bc" = time:o ] && [ -n "$bo" ]; then wt+="$bo"$'\n'
                fi ;;
              *:-*) shift ;;
              *) break ;;
            esac
          done
          case "$wn" in timeout | gtimeout) [ $# -gt 0 ] && shift ;; esac ;;
        *) break ;;
      esac
    done
    if $xin && [ $# -gt 0 ]; then
      IN=${1##*/}; IN=${IN//[!A-Za-z0-9_]/_}; IN="\${${MK}__IN_${IN}__}"
      if [ -n "$xr" ]; then
        ops=(); for a in "$@"; do ops+=("${a//"$xr"/$IN}"); done; set -- "${ops[@]}"
      else set -- "$@" "$IN"
      fi
    fi
    # the name the shell reads: \rm, s''ed and /bin/rm are rm
    verb=${1:-}; [ $# -gt 0 ] && shift
    verb=${verb//\\/}; verb=${verb//"''"/}; verb=${verb//'""'/}; verb=${verb##*/}
    # git's global options come before the subcommand: -C <dir> (its operands are relative to <dir>), -c,
    # --git-dir and --work-tree (then the guard can't tell where its operands are: as after a cd), …
    # A -C folder the guard can't read (quoted text, $, `, a glob): judged as after a cd (gunk).
    gdir=""; gacd=$genv; gunk=false; gsub=""; gitmv=false
    if [ "$verb" = git ]; then
      while [ $# -gt 0 ]; do
        case "$1" in
          -C | -C?*)
            if [ "$1" = -C ]; then w=${2:-.}; shift; [ $# -gt 0 ] && shift; else w=${1#-C}; shift; fi
            case "$w" in
              *_Q_* | *'$'* | *'`'* | *[*?[]*) gdir=""; gunk=true ;;
              /*) gdir=$w; gunk=false ;;
              *) $gunk || gdir=${gdir:+$gdir/}$w ;;
            esac ;;
          --git-dir | --work-tree) gacd=true; shift; [ $# -gt 0 ] && shift ;;
          --git-dir=* | --work-tree=*) gacd=true; shift ;;
          -c | --namespace | --config-env | --exec-path) shift; [ $# -gt 0 ] && shift ;;
          -*) shift ;;
          *) break ;;
        esac
      done
      $gunk && gacd=true
      gsub=${1:-}; [ $# -gt 0 ] && shift
      [ "$gsub" = mv ] && { verb="mv"; gitmv=true; }
    fi
    # redirections: > file and >> file (not >&2)
    case "$part" in *'>'*)
      printf '%s\n' "$part" | grep -oE '[0-9]?>>?[[:space:]]*[^[:space:]&>|;<]+' | sed -E 's/^[0-9]?>>?[[:space:]]*//' | emit_all "" "$after_cd" false ;;
    esac
    {
    printf '%s' "$wt"
    case "$verb" in
      find) find_targets "$@" ;;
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
                "'_Q_'" | '"_Q_"') if $script_seen; then echo "${MK}__ANY__"; else script_seen=true; fi ;;   # the script, or a name we can't read
                *) if $script_seen; then echo "$a"; else script_seen=true; fi ;;
              esac
              prev=$a
            done ;;
        esac ;;
      tee | touch | truncate | rm | rmdir)
        # rm -r / -d and rmdir remove folders: f (after a cd, refused for a work item's folder or one holding
        # them). rmdir only removes empty folders: judged only after a cd.
        fl=-
        case "$verb" in
          rmdir) fl=f ;;
          rm) for a in "$@"; do case "$a" in --recursive | --dir) fl=f ;; --*) ;; -*[rRd]*) fl=f ;; esac; done ;;
        esac
        if [ "$verb" != rmdir ] || $after_cd; then
          for a in "$@"; do case "$a" in -* | "''" | '""') ;; "'_Q_'" | '"_Q_"') out "${MK}__ANY__" - "$fl" ;; *) out "$a" - "$fl" ;; esac; done
        fi ;;
      cp | mv | install | ln)
        # The destination is -t's value, else the last operand; the other operands are sources (the values of
        # install -m/-o/-g and of -S are skipped: as sources they'd make the destination look like a folder).
        # Into a folder (an existing one, one ending in /, -t's, or with several sources; not with -T) the
        # shell writes <folder>/<name of each source>; a source ending in / or /., ., a glob or a name we
        # can't read copies contents, so the folder itself is a target too. A destination that isn't there yet may be a folder an earlier command made (mkdir x &&
        # cp a x): <destination>/<name> is a target too. mv removes its sources: they're targets as well, and
        # a hard link (ln, cp -l) shares its source, so writing either changes both: its sources too. A
        # place that a folder (mv, ln, cp -R) may land on is marked n: there it can't be a work item's folder,
        # docs/work or docs/work/<x>. A place a link lands on (ln, cp -s/-l, a symlink moved or copied) is
        # marked l: nothing else the command writes may be at or under it.
        dest=""; tdir=false; notdir=false; skip=false; skipo=false; dd=false; srcs=""; n=0; folders=false; link=false; hard=false; dry=false
        case "$verb" in mv | ln) folders=true ;; esac
        [ "$verb" = ln ] && { link=true; hard=true; }
        for a in "$@"; do
          if $skip; then skip=false; dest=$a; tdir=true; continue; fi
          if $skipo; then skipo=false; continue; fi
          if ! $dd; then
            case "$verb:$a" in
              cp:--recursive | cp:--archive | cp:-[rRa]* | cp:-[!-]*[rRa]*) folders=true ;;
            esac
            case "$verb:$a" in
              cp:--link) link=true; hard=true ;;
              cp:--symbolic-link) link=true ;;
              ln:--symbolic) hard=false ;;
              *:--*) ;;
              ln:-*s*) hard=false ;;
              cp:-*l*) link=true; hard=true ;;
              cp:-*s*) link=true ;;
            esac
            if $gitmv; then case "$a" in -n | --dry-run | -[!-]*n*) dry=true ;; esac; fi
            case "$a" in
              --) dd=true; continue ;;
              -t | --target-directory) skip=true; continue ;;
              --target-directory=*) dest=${a#*=}; tdir=true; continue ;;
              -T | --no-target-directory) notdir=true; continue ;;
              --suffix | --mode | --owner | --group) skipo=true; continue ;;   # a value follows: no source
              --*) continue ;;
              -t?*) dest=${a#-t}; tdir=true; continue ;;
              -[!-]*t) skip=true; continue ;;
              -[!-]*T*) notdir=true; continue ;;
            esac
            # an option's value (install -m/-o/-g, -S: a backup suffix) is no source
            case "$verb:$a" in install:-*[mogS] | cp:-*S | mv:-*S | ln:-*S) skipo=true; continue ;; esac
            case "$a" in
              -?*) continue ;;
            esac
          fi
          srcs+="$a"$'\n'; n=$((n + 1))
        done
        if ! $tdir && [ "$n" -gt 0 ]; then
          dest=$(printf '%s' "$srcs" | tail -n 1); srcs=$(printf '%s' "$srcs" | sed '$d'); n=$((n - 1))
          [ -n "$srcs" ] && srcs+=$'\n'
        fi
        if [ -n "$dest" ] && ! $dry; then
          into=false; at=false; dx=$dest   # dx: where it is, with ~ and $HOME worked out, for the -d test
          if $HOME_OK; then
            # shellcheck disable=SC2088  # matching the literal words ~/ and $HOME/ that the command carries
            case "$dest" in
              '~' | '$HOME' | '${HOME}') dx=$HOME ;;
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
            nk=-; fl=""
            $folders && may_be_folder "$s" "$after_cd" && nk=n
            if $link || { $folders && [ -L "${s%/}" ]; }; then fl+=l; fi
            $folders && fl+=f
            if $folders && { case "$s" in /*) true ;; *) ! $after_cd ;; esac; } && [ -f "${s%/}/work.md" ]; then fl+=w; fi
            sfx=$'\t'$nk$'\t'${fl:--}
            [ "$verb" = mv ] && out "$s" - f
            $hard && echo "$s"
            if ! $into; then
              echo "$dest$sfx"
              if ! $notdir && [ "$n" -eq 1 ] && [ ! -e "$dx" ]; then
                b=${s%/}; b=${b##*/}
                case "$s" in *'$'*) case "$b" in *'$'* | *'}'*) b='*' ;; esac ;; esac   # a name made at run time: its last part is any name
                case "$b" in "" | . | .. | "'_Q_'" | '"_Q_"') ;; *) echo "${dest%/}/$b$sfx" ;; esac
              fi
              continue
            fi
            $at && echo "${dest%/}$sfx"
            case "$s" in */ | */. | . | "'_Q_'" | '"_Q_"' | *[*?[]*) echo "$dest$sfx" ;; esac
            case "$s" in "'_Q_'" | '"_Q_"') continue ;; esac
            b=${s%/}; b=${b##*/}
            case "$s" in *'$'*) case "$b" in *'$'* | *'}'*) b='*' ;; esac ;; esac
            [ -n "$b" ] && echo "${dest%/}/$b$sfx"
          done <<<"$srcs"
          $into || [ -n "$srcs" ] || echo "$dest"
        fi ;;
      patch)
        # The files the patch names (with -p; without it, every suffix of each), under -d; the file to patch
        # (first operand), -o and -r files. The patch: -i, the second operand, a < file input or a heredoc;
        # standard input or a file the guard can't read: __PATCH__ (refused).
        st=-1; pdir=""; write=true; pos=(); pin=""; skipv=""; dd=false
        for a in "$@"; do
          if [ -n "$skipv" ]; then
            case "$skipv" in p) st=$a ;; d) pdir=$a ;; i) pin=$a ;; o) echo "$a" ;; esac
            skipv=""; continue
          fi
          if ! $dd; then
            case "$a" in
              --) dd=true; continue ;;
              --dry-run) write=false; continue ;;
              -p) skipv=p; continue ;;
              -p*) st=${a#-p}; continue ;;
              --strip=*) st=${a#*=}; continue ;;
              -d) skipv=d; continue ;;
              -d*) pdir=${a#-d}; continue ;;
              --directory=*) pdir=${a#*=}; continue ;;
              -i) skipv=i; continue ;;
              -i*) pin=${a#-i}; continue ;;
              --input=*) pin=${a#*=}; continue ;;
              -o | -r) skipv=o; continue ;;
              -o* | -r*) echo "${a#-?}"; continue ;;
              --output=* | --reject-file=*) echo "${a#*=}"; continue ;;
              -B | -D | -F | -V | -Y | -g | -z) skipv=x; continue ;;
              -*) continue ;;
            esac
          fi
          pos+=("$a")
        done
        if $write; then
          [ ${#pos[@]} -gt 0 ] && echo "${pdir:+${pdir%/}/}${pos[0]}"
          [ -z "$pin" ] && [ ${#pos[@]} -gt 1 ] && pin=${pos[1]}
          [ -z "$pin" ] && pin=$infile
          case "$pin" in
            "$MK"__HEREDOC__) src=${MK}__HD__ ;;
            *) if patch_file "$pin" ""; then src=$REPLY; else src=${MK}__UNREAD__; fi ;;
          esac
          patch_out patch "$st" "$pdir" false "$src"
        fi ;;
      git)
        case "$gsub" in
          apply | am)
            # The files the patches name (-p<n>, default 1; --directory), judged from the repository root and
            # from the folder git runs in. git apply --check/--stat/--numstat/--summary (without --apply) and
            # --cached (without --index) write no file; git am --continue/--skip/--abort use a patch git kept:
            # any file. Patches: file operands, else a < file input or a heredoc; standard input, - or a file
            # the guard can't read: __PATCH__ (refused).
            st=1; pdir=""; info=false; apply=false; cached=false; index=false; ctl=""; files=(); skipv=""; dd=false
            for a in "$@"; do
              if [ -n "$skipv" ]; then case "$skipv" in p) st=$a ;; d) pdir=$a ;; esac; skipv=""; continue; fi
              if ! $dd; then
                case "$a" in
                  --) dd=true; continue ;;
                  -p) skipv=p; continue ;;
                  -p*) st=${a#-p}; continue ;;
                  --directory) skipv=d; continue ;;
                  --directory=*) pdir=${a#*=}; continue ;;
                  --check | --stat | --numstat | --summary) info=true; continue ;;
                  --apply) apply=true; continue ;;
                  --cached) cached=true; continue ;;
                  --index | -3 | --3way) index=true; continue ;;
                  --continue | -r | --resolved | --skip | --abort) ctl=any; continue ;;
                  --quit | --show-current-patch*) ctl=none; continue ;;
                  -*) continue ;;
                esac
              fi
              files+=("$a")
            done
            if [ "$ctl" = any ]; then echo "${MK}__ANY__"
            elif [ -z "$ctl" ] && { ! $info || $apply; } && { ! $cached || $index; }; then
              srcs_p=()
              for a in ${files[@]+"${files[@]}"}; do
                if patch_file "$a" "$gdir"; then srcs_p+=("$REPLY"); else srcs_p+=("${MK}__UNREAD__"); fi
              done
              if [ ${#srcs_p[@]} -eq 0 ]; then
                case "$infile" in
                  "$MK"__HEREDOC__) srcs_p=("${MK}__HD__") ;;
                  *) if patch_file "$infile" ""; then srcs_p=("$REPLY"); else srcs_p=("${MK}__UNREAD__"); fi ;;
                esac
              fi
              both=true; [ -z "$gdir" ] && [ "$PWD" -ef "$ROOT" ] && both=false
              patch_out "git $gsub" "$st" "$pdir" "$both" "${srcs_p[@]}"
            fi ;;
          stash)
            # pop, apply (and branch) write what the stash holds: the files it changed and its untracked ones
            case "${1:-}" in pop | apply | branch)
              ssub=$1; shift; ref=""; bn=""
              for a in "$@"; do case "$a" in -*) ;; *) if [ "$ssub" = branch ] && [ -z "$bn" ]; then bn=$a; else ref=$a; fi ;; esac; done
              case "$ref" in "") ref='stash@{0}' ;; *[!0-9]*) ;; *) ref="stash@{$ref}" ;; esac
              case "$ref" in
                *_Q_* | *'$'*) echo "${MK}__ANY__" ;;
                *) if git -C "$ROOT" rev-parse -q --verify "$ref^{commit}" >/dev/null 2>&1; then
                     { git -C "$ROOT" diff --name-only -z "$ref^1" "$ref" -- 2>/dev/null
                       if git -C "$ROOT" rev-parse -q --verify "$ref^3" >/dev/null 2>&1; then git -C "$ROOT" ls-tree -r -z --name-only "$ref^3" 2>/dev/null; fi
                     } | tr '\0' '\n' | cap_paths "$ROOT/" false
                   fi ;;
              esac ;;
            "" | push | save | -*)
              # a push (docs/work/2026-12-12-guard-runtime) rewrites the files that differ from HEAD (worktree or
              # index), and with -u / -a removes the untracked (and ignored) ones: those files are targets.
              # Pathspecs (after --, or any operand of push; save's operands are its message) are read from the
              # folder the command runs in; one the guard can't read, or after a cd, means the whole repository.
              ssub=push; case "${1:-}" in push | save) ssub=$1; shift ;; esac
              untr=""; specs=(); whole=false; dd=false; skipv=false
              for a in "$@"; do
                if $skipv; then skipv=false; continue; fi
                if ! $dd; then
                  case "$a" in
                    --) dd=true; continue ;;
                    --include-untracked) untr=u; continue ;;
                    --all) untr=a; continue ;;
                    --message | --pathspec-from-file) skipv=true; [ "$a" = --message ] || whole=true; continue ;;
                    --pathspec-from-file=*) whole=true; continue ;;
                    --*) continue ;;
                    -*) case "$a" in *a*) untr=a ;; *u*) untr=u ;; esac; case "$a" in *m) skipv=true ;; esac; continue ;;
                  esac
                fi
                [ "$ssub" = save ] && break
                specs+=("$a")
              done
              for a in ${specs[@]+"${specs[@]}"}; do case "$a" in *_Q_* | *'$'* | *'`'*) whole=true ;; esac; done
              if $after_cd || $gunk || $gacd; then whole=true; fi
              gd=$PWD; [ -n "$gdir" ] && case "$gdir" in /*) gd=$gdir ;; *) gd="$PWD/$gdir" ;; esac
              if $whole || [ ${#specs[@]} -eq 0 ]; then gd=$ROOT; specs=(.); fi
              { git -C "$gd" -c diff.relative=false diff --name-only -z HEAD -- "${specs[@]}" 2>/dev/null
                case "$untr" in
                  u) git -C "$gd" ls-files -o -z --exclude-standard --full-name -- "${specs[@]}" 2>/dev/null ;;
                  a) git -C "$gd" ls-files -o -z --full-name -- "${specs[@]}" 2>/dev/null ;;
                esac
              } | tr '\0' '\n' | cap_paths "$ROOT/" false ;;
            esac ;;
          reset)
            # --hard, --merge and --keep write the worktree: the repository folder, restored from the commit
            # (refused while it would undo a work.md not committed); --soft, --mixed and paths write no file
            mode=""; commit=""
            for a in "$@"; do
              case "$a" in --hard | --merge | --keep) mode=$a ;; --) break ;; -*) ;; *) [ -n "$commit" ] || commit=$a ;; esac
            done
            [ -z "$mode" ] || out "$ROOT" "g:${commit:-HEAD}" ;;
          clean)
            # The paths (none: the repository folder), kind c: a folder holding work items is refused only if
            # the clean could remove a work.md (an untracked one). -n writes nothing.
            dry=false; x=""; paths=""; skipv=false; dd=false
            for a in "$@"; do
              if $skipv; then skipv=false; continue; fi
              if ! $dd; then
                case "$a" in
                  --) dd=true; continue ;;
                  --dry-run) dry=true; continue ;;
                  --exclude) skipv=true; continue ;;
                  --*) continue ;;
                  -*) o=${a#-}; o=${o%%e*}
                      case "$o" in *n*) dry=true ;; esac
                      case "$o" in *[xX]*) x=x ;; esac
                      [ "${a#-"$o"}" = e ] && skipv=true
                      continue ;;
                esac
              fi
              case "$a" in "'_Q_'" | '"_Q_"' | :* | /*[*?[]*) a=$ROOT ;; *[*?[]*) $after_cd || a=$ROOT ;; esac
              paths+="$a"$'\n'
            done
            if ! $dry; then
              [ -n "$paths" ] || paths="$ROOT"$'\n'
              printf '%s' "$paths" | while IFS= read -r a; do out "$a" "c:$x" f; done
            fi ;;
          checkout | restore | rm)
            # After --, every operand is a path; before it, only checkout's first operand can be a branch
            # or commit (then it's the source). Paths are judged whether or not they exist; a pattern (a
            # glob, quoted text, :/ magic, --pathspec-from-file) as the repository folder. The source decides
            # whether a folder's work.md files would change. git restore --staged (-S) without --worktree (-W)
            # only changes the index: no file is written; with both and no source, it restores from HEAD. Git
            # takes a unique prefix of a long option (--so, --st, --w). git rm --cached and -n write no file;
            # a folder holding work items is refused, unless the operand is a pattern that can't name a work.md.
            sub=$gsub; dd=false; skipv=""; first=true; src=""; paths=""; staged=false; wtree=false; nowrite=false; rfl=-
            for a in "$@"; do
              if [ -n "$skipv" ]; then [ "$skipv" = s ] && src=$a; skipv=""; continue; fi
              if ! $dd; then
                case "$a" in
                  --) dd=true; continue ;;
                  --pathspec-fr*=*) paths+="$ROOT"$'\t-\n'; continue ;;
                  --pathspec-fr*) paths+="$ROOT"$'\t-\n'; skipv=p; continue ;;
                esac
                if [ "$sub" = rm ]; then
                  case "$a" in
                    --cached | --dry-run) nowrite=true ;;
                    --*) ;;
                    -*) case "$a" in *n*) nowrite=true ;; esac; case "$a" in *r*) rfl=f ;; esac ;;
                  esac
                  case "$a" in -*) continue ;; esac
                else
                  case "$a" in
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
              fi
              first=false; pk=-
              case "$a" in
                "'_Q_'" | '"_Q_"' | :*) a=$ROOT ;;
                *[*?[]*)
                  if [ "$sub" = rm ]; then pk='?'   # a pattern: worked out below, once -r is known
                  else case "$a" in /*) a=$ROOT ;; *) $after_cd || a=$ROOT ;; esac
                  fi ;;
              esac
              paths+="$a"$'\t'"$pk"$'\n'
            done
            if [ "$sub" = rm ]; then
              $nowrite || printf '%s' "$paths" | while IFS=$'\t' read -r a pk; do
                [ "$pk" = '?' ] && { rm_pattern "$a" "$rfl"; a=$REPLY; pk=$PK; }
                out "$a" "$pk" "$rfl"
              done
            else
              if [ "$sub" = restore ] && $staged; then
                if $wtree; then src=${src:-HEAD}; else paths=""; fi
              fi
              printf '%s' "$paths" | while IFS=$'\t' read -r a pk; do out "$a" "g:$src"; done
            fi ;;
        esac ;;
    esac
    } | emit_all "$gdir" "$after_cd" "$gacd"
  } 3>&1
}
targets=$(list_targets)
case "$targets" in *"$MK"__PFAIL__*) pfail target ;; esac   # a parsing step inside (the split, find, a patch) failed
[ -n "$targets" ] || [ -n "$pre" ] || exit 0
root_phys

reasons=$pre
add() { reasons+="$1"$'\n'; }
# Caches, so that judging many paths (a brace list's words, a patch's paths) stays cheap. PD: where each
# folder really is. For paths primed by prime_paths (two git calls for all of them): which ones git ignores.
# edit_allowed's answer depends on a normalised path only through the path rules it matches (always-editable
# paths, the tiers' path rules: RULES, loaded by prime_paths), so paths that match the same ones share it.
PD_CACHE=$'\n'; IGN_PRIMED=$'\n'; IGN_YES=$'\n'; RULES=(); EA_K=(); EA_R=(); EA_W=()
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
  local rels=$1 x rule m rel
  [ -n "$rels" ] || return 0
  # git check-ignore exits 1 when nothing is ignored; anything else leaves the paths unprimed
  if x=$(while IFS= read -r rel; do printf '%s\0%s/\0' "$rel" "$rel"; done <<<"$rels" |
         git -C "$ROOT" check-ignore -z --stdin 2>/dev/null | tr '\0' '\n'; exit "${PIPESTATUS[1]}") || [ $? -eq 1 ]; then
    IGN_PRIMED+=$rels$'\n'
    x=$(while IFS= read -r rel; do [ -n "$rel" ] && printf '%s\n' "${rel%/}"; done <<<"$x" | sort -u)
    if [ -n "$x" ]; then
      # git check-ignore leaves tracked paths out, but not rel/ (not in the index): a tracked file under an
      # ignore rule (src/keep.log with *.log) is reported through it. One git ls-files for all of them.
      m=$'\n'$(while IFS= read -r rel; do printf ':(literal)%s\0' "$rel"; done <<<"$x" | xargs -0 git -C "$ROOT" ls-files -z -- 2>/dev/null | tr '\0' '\n')$'\n'
      while IFS= read -r rel; do case "$m" in *$'\n'"$rel"$'\n'*) ;; *) IGN_YES+=$rel$'\n' ;; esac; done <<<"$x"
    fi
  fi
  [ ${#RULES[@]} -gt 0 ] && return 0
  while IFS= read -r rule; do [ -n "$rule" ] && RULES+=("$rule"); done < <(printf '%s\n' "$EXEMPT_REGEX" "$DEFAULT_TEST_PATHS"
    cfg --arg ts "$TIERS" '($ts | split(" ")) as $t | (.process.path_rules // {}) | .[$t[]] // empty')
}
ignored() {   # ignored REL -> 0 if git ignores REL (or a folder of that name) and doesn't track it
  case "$IGN_PRIMED" in *$'\n'"$1"$'\n'*)
    case "$IGN_YES" in *$'\n'"$1"$'\n'*) return 0 ;; *) return 1 ;; esac ;;
  esac
  git -C "$ROOT" check-ignore -- "$1" "$1/" >/dev/null 2>&1 || return 1
  [ -z "$(git -C "$ROOT" ls-files -- ":(literal)$1" 2>/dev/null)" ]
}
allowed() {   # allowed REL -> EA_RC and EA_WHY: edit_allowed's answer, shared by paths with the same key
  local key="" r i=0
  if [ ${#RULES[@]} -gt 0 ]; then
    case "/$1/" in *//* | */./* | */../*) ;; *)
      for r in "${RULES[@]}"; do if [[ $1 =~ $r ]]; then key+="1"; else key+="0"; fi; done ;;
    esac
  fi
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
  l=$(name_fold "$1")
  case "$l" in
    "" | docs | docs/work) for w in "$ROOT_PHYS"/docs/work/*/work.md; do [ -f "$w" ] && return 0; done; return 1 ;;
    docs/work/*/*) return 1 ;;
    docs/work/*) [ -f "$2/work.md" ] ;;
    *)   # another spelling the file system folds to docs, docs/work or an item (one fold doesn't cover)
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
# restore_changes SOURCE REL -> REPLY: the work.md files under REL (empty: the repository) that git checkout /
# restore from SOURCE would change (from a source, those that differ from it in the worktree or the index;
# from the index, those that differ in the worktree); empty if none
restore_changes() {
  local src=$1 rel=$2 changed
  case "$src" in
    -* | *_Q_*) REPLY="its work.md files (the guard can't read the source)"; return ;;
  esac
  if changed=$(git -C "$ROOT" diff --name-only ${src:+"$src"} -- "${rel:-.}" 2>/dev/null) &&
     { [ -z "$src" ] || changed+=$'\n'$(git -C "$ROOT" diff --cached --name-only "$src" -- "${rel:-.}" 2>/dev/null); }; then
    REPLY=$(grep -Ei '^docs/work/[^/]+/work\.md$' <<<"$changed" | sort -u | tr '\n' ' ' | sed 's/ $//')
  else
    REPLY="its work.md files (git couldn't compare it with the source)"
  fi
}
# judge_folder PHYS REL KIND: a folder is judged by what it holds
judge_folder() {
  local p=$1 rel=$2 kind=$3 shown=${2:-the repository folder} src changed why xs
  if holds_items "$rel" "$p"; then
    case "$kind" in
      g:*)   # git checkout / restore: refused only if it would change a work.md
        restore_changes "${kind#g:}" "$rel"; changed=$REPLY
        if [ -n "$changed" ]; then
          add "- $shown: restoring it would undo uncommitted changes to $changed (records only .oomm/oomm.sh writes): commit them first, or name the files you mean."
          return
        fi ;;
      c:*)   # git clean: refused only if it could remove a work.md (an untracked one; ignored ones with -x/-X)
        xs=--exclude-standard; [ "$kind" = c:x ] && xs=""
        changed=$(git -C "$ROOT" ls-files -o -z ${xs:+"$xs"} -- "${rel:-.}" 2>/dev/null | tr '\0' '\n' |
          kfold_stream | grep -iE '^docs/work/[^/]+/work\.md$' | sort -u | tr '\n' ' ' | sed 's/ $//')
        if [ -n "$changed" ]; then
          add "- $shown: git clean would remove $changed (work items' records not yet committed). Commit them first, or name the files to clean."
          return
        fi ;;
      p) ;;   # a git rm pattern that can't name a work.md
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
      lr=$(name_fold "$rel"); nw=false
      case "$lr" in
        docs/work/*/*) ;;
        docs/work | docs/work/*) nw=true ;;
        */*/*/*) ;;
        *)   # another spelling the file system folds to docs/work (one fold doesn't cover)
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
BRACE_RE='\{([^{}]*)\}'
glob_matches() {
  local pat lit rest m b q r hit w
  local m1=$'\001'
  # a brace list not expanded that holds / or .. could name any file (tests/{../src/a.js,x}): refused
  case "$1" in *\{*,*\}*)
    w=$1
    while [[ $w =~ $BRACE_RE ]]; do
      case "${BASH_REMATCH[1]}" in *,*/* | */*,* | *,*..* | *..*,*)
        add "- ${1#"$PWD"/}: a brace list the guard didn't expand (this command's lists make more than 64 words) holds / or .., so it could name any file, a work.md too. Split the command, or name the files."
        return ;;
      esac
      w=${w/"${BASH_REMATCH[0]}"/@}
    done ;;
  esac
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
    hit=false; kfold "$m"; b=${REPLY##*/}
    case "$b" in [wW][oO][rR][kK].[mM][dD]) hit=true ;; esac
    if ! $hit && [ -d "$m" ]; then
      case "$REPLY" in *[dD][oO][cC][sS] | *[dD][oO][cC][sS]/[wW][oO][rR][kK] | *[dD][oO][cC][sS]/[wW][oO][rR][kK]/*) hit=true ;; esac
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

# Links this command makes (l): no other target may be at or under the place one lands, since the guard
# resolves paths before the command runs. A place it can't read (quoted text, $, a glob) leaves every other
# target unknown. Plain targets are primed in one batch when there are many (patch and stash paths).
PLACES=$'\n'; UNREAD_PLACE=false; rels=""; nt=0
while IFS= read -r line; do
  t=${line%%$'\t'*}; fl=${line##*$'\t'}
  case "$fl" in
    *l*)
      case "$t" in
        "$MK"__ANY_CD__ | "$MK"__WORKMD_CD__ | "$MK"__FOLDER_CD__*) ;;
        "$MK"* | *'$'* | *_Q_* | *[*?[]*) UNREAD_PLACE=true ;;
        *) case "$t" in /*) a=$t ;; *) a="$PWD/$t" ;; esac
           paths_of "$a"; PLACES+=$(name_fold "${PATHS%%$'\n'*}")$'\n' ;;
      esac ;;
    *) case "$t" in "$MK"* | *["*?[{"]*) ;; *) nt=$((nt + 1)) ;; esac ;;
  esac
done <<<"$targets"
if [ "$nt" -ge 8 ]; then
  while IFS= read -r line; do
    t=${line%%$'\t'*}
    case "$t" in "$MK"* | *["*?[{"]*) continue ;; /*) a=$t ;; *) a="$PWD/$t" ;; esac
    paths_of "$a"
    while IFS= read -r p; do
      rel=$(in_root "$p") && [ -n "$rel" ] || continue
      case "/$rel/" in *//* | */./* | */../*) ;; *) rels+=$rel$'\n' ;; esac
    done <<<"$PATHS"
  done <<<"$targets"
  prime_paths "$(sort -u <<<"${rels%$'\n'}")"
fi
# through_link ABS -> 0 if ABS is at or under a place a link made by this command lands (WHERE: that place)
through_link() {
  local p pl
  $UNREAD_PLACE && { WHERE="a name the guard can't read"; return 0; }
  [ "$PLACES" != $'\n' ] || return 1
  paths_of "$1"
  while IFS= read -r p; do
    p=$(name_fold "$p")
    while IFS= read -r pl; do
      [ -n "$pl" ] || continue
      case "$p" in "$pl" | "$pl"/*) WHERE=$pl; return 0 ;; esac
    done <<<"$PLACES"
  done <<<"$PATHS"
  return 1
}

# How the messages name the unknown folder: after a cd, or after a word that may be a function, alias or
# sourced file (CDNAME), or under git options the guard can't place
if $CD_REAL; then AFTER="after a cd"
elif $CDLIKE; then AFTER="after $CDNAME (it may be a shell function, alias or sourced file that changes folder)"
else AFTER="under git -C, --git-dir or --work-tree with a folder the guard can't read"
fi
while IFS= read -r line; do
  t=${line%%$'\t'*}; line=${line#*$'\t'}; kind=${line%%$'\t'*}; fl=${line#*$'\t'}
  [ "$kind" = - ] && kind=""
  case "$t" in "" | "''" | '""' | "'_Q_'" | '"_Q_"') continue ;; esac
  # a target other than a link's own place, while this command makes links
  chk=false
  case "$fl:$t" in
    *l*:*) ;;
    *:"$MK"*) chk=$UNREAD_PLACE ;;
    *) { $UNREAD_PLACE || [ "$PLACES" != $'\n' ]; } && chk=true ;;
  esac
  if $chk; then
    case "$t" in /* | "$MK"*) abs=$t ;; *) abs="$PWD/$t" ;; esac
    if through_link "$abs"; then
      add "- ${t#"$MK"__}: written through a link this command makes ($WHERE); the guard checks paths before the command runs, so it can't tell where this lands. Make the link in one command and use it in the next (the guard then follows the link)."
      continue
    fi
  fi
  case "$t" in
    "$MK"__ANY__)
      why=$(edit_allowed "__any_code_file__") || add "- this command can change code:"$'\n'"$why"
      continue ;;
    "$MK"__WORKMD_CD__)
      add "- a name that could be a work.md, $AFTER: change a work item's phase and approvals with .oomm/oomm.sh, and its other parts with the file edit tool, not the shell (if it isn't a work item's, write it as an absolute path)."
      continue ;;
    "$MK"__FOLDER_CD__*)
      add "- ${t#"$MK"__FOLDER_CD__}, $AFTER: it could be a work item's folder or one holding them, which the shell may not remove, move or replace. If it isn't one, write it as an absolute path."
      continue ;;
    "$MK"__ANY_CD__)
      if ! $CD_REAL && $CDLIKE; then
        why=$(edit_allowed "__any_code_file__") || add "- a relative path: $CDNAME may be a shell function, alias or sourced file that changes folder, so the guard can't tell which file the path names and it counts as code. Use an absolute path ($ROOT/…); that is not a work-around:"$'\n'"$why"
      else
        why=$(edit_allowed "__any_code_file__") || add "- a relative path $AFTER: the guard can't tell which file it names, so it counts as code. Write it as an absolute path ($ROOT/…); that is not a work-around:"$'\n'"$why"
      fi
      continue ;;
    "$MK"__RESTORE_CD__)
      restore_changes "${kind#g:}" ""
      if [ -n "$REPLY" ]; then
        src=${kind#g:}
        if [ -n "$src" ]; then what="overwrite $REPLY, which differs from $src"; else what="undo uncommitted changes to $REPLY"; fi
        add "- a relative path $AFTER: it could be a folder holding work items, and git checkout/restore of it could $what (records only .oomm/oomm.sh writes). Commit them first, or write the path as an absolute path."
      fi
      continue ;;
    "$MK"__WORKMD_RT__*)
      add "- ${t#"$MK"__WORKMD_RT__}: a file name made when the command runs (a variable, \$(…), a loop or xargs input); the guard can't tell which file it is, and it could be a work item's work.md, which only .oomm/oomm.sh writes. Write the path out, or set the variable to a plain path earlier in the same command; a glob or find … -exec is judged by what it matches."
      continue ;;
    "$MK"__FOLDER_RT__*)
      add "- ${t#"$MK"__FOLDER_RT__}: a folder name made when the command runs; it could be a work item's folder or one holding them, which the shell may not remove, move or replace. Write the path out."
      continue ;;
    "$MK"__ANY_RT__*)
      [ -n "${ANYWHY+x}" ] || { ANYWHY=$(edit_allowed "__any_code_file__"); ANYRC=$?; }
      [ "$ANYRC" = 0 ] || add "- ${t#"$MK"__ANY_RT__}: a file name made when the command runs, so the guard can't tell which file it names and it counts as code. Write the path out (an absolute path is fine); that is not a work-around:"$'\n'"$ANYWHY"
      continue ;;
    "$MK"__RESTORE_RT__)
      restore_changes "${kind#g:}" ""
      if [ -n "$REPLY" ]; then
        src=${kind#g:}
        if [ -n "$src" ]; then what="overwrite $REPLY, which differs from $src"; else what="undo uncommitted changes to $REPLY"; fi
        add "- a path made when the command runs: it could be a folder holding work items, and git checkout/restore of it could $what (records only .oomm/oomm.sh writes). Commit them first, or write the path out."
      fi
      continue ;;
    "$MK"__PATCH__*)
      add "- ${t#"$MK"__PATCH__}: reads a patch the guard can't see (standard input, or a file that isn't there yet), so it could change any file, a work.md too. Save the patch to a file and apply that file."
      continue ;;
  esac
  case "$t" in /*) abs=$t ;; *) abs="$PWD/$t" ;; esac
  judge "$abs" "$kind"
  case "$t" in *[*?[]* | {*,*}* | *[!$]{*,*}* | {*..*}* | *[!$]{*..*}*) judge_glob "$abs" "$kind" ;; esac
done <<<"$targets"

[ -z "$reasons" ] && exit 0
block "Blocked: this shell command changes files the Oomm process doesn't allow yet on branch '$(current_branch)', or can't be checked.
$reasons
Don't work around this with another command or tool; finish the missing step first, or ask the user."
