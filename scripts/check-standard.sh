#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# check-standard.sh - docs consistency for a repo that adopted llm_vibecoding_standard.
# Run from the repo root (`make docs-check` via standard.mk, `just docs-check` via
# standard.just; `--progress`, `make progress`, prints the project's progress instead, rule 36).
# Every check skips with a notice
# when its input file is absent (mid-adoption) and fails loudly otherwise. Exit 1 on any
# failure. Its settings come from `standard.toml` (2.22.0, the reader below; before 2.22.0 they
# were STANDARD_* variables in the build file). [docs] width overrides the 128-column prose
# limit; 0 turns the width pass off (research repos). [docs] typography = "fail" turns the
# typography note (dashes, smart quotes, ellipsis, emoji in docs) into a failure, fenced code
# blocks exempt; default note. [checks] skip lists docs the check never reads (fork only).
# [code] unicode_files lists code files that must keep their non-ASCII (each backed by a
# D-row): localized UI text or a test of it, a test fixture of real data (accented names), a file
# the repo never edits (an applied migration); they skip the ASCII pass and still get the
# typography note (2.9.0, a Czech dashboard; 2.14.0, an adopter's frozen migration and real-name
# fixtures). [code] fork_base = "<git ref>" (forks): the code-ASCII pass reads only lines ADDED
# since that ref, so upstream's unicode is not this fork's problem (from a fork adopter's request).
# `--settings` (`make settings`) prints the settings that differ from the defaults and where each
# came from; `--setting <section.key>` prints one value, for the hooks.
#
# Not checked, manual: every PROPOSED line in RESEARCH_*.md has a ruling in DESIGN.
# shellcheck disable=SC2154 # the S_* settings are assigned by eval "$settings" below
set -u
rc=0
# One reading of a `waits on` id, for check 18 and the --progress mode (2.20.0): `T-nnn`, `H-n`,
# `Q-n` or `O-n`, a T, Q or O id may carry `<repo>:`, and `upstream <ref>` names a wait outside the
# owner's tools (a pull request, an issue, a release), which no tool here can see done.
# `<repo>:handoff YYYY-MM-DD` (2.21.0) is an ask sent to that repo by the handoff of that date, with
# no row there yet; never ready, and replaced by `<repo>:T-nnn` once the receiver names its row.
WAIT_ONE='(([A-Za-z0-9_.-]+:)?[TQO]-[0-9]+|[A-Za-z0-9_.-]+:handoff [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
WAIT_ONE="$WAIT_ONE"'|H-[0-9]+|upstream [^,;()]+)'
# The H-n items TODO_human.md holds now: `**H-n**` items and `### H-n` headings (2.18.0).
h_items() { [ -f TODO_human.md ] && grep -oE '[*][*]H-[0-9]+[*][*]|^#+ +H-[0-9]+' TODO_human.md \
    | grep -oE 'H-[0-9]+' | tr '\n' ' '; }
fail() { printf 'check: %s\n' "$*" >&2; rc=1; }
skip() { printf 'check: skip: %s\n' "$*"; }
# Settings (2.22.0, README "Settings"): `standard.toml` in the repo root wins, then an old STANDARD_*
# variable (a build-file line, or a hook installed before 2.22.0), then the owner's global file
# (`$XDG_CONFIG_HOME/llm_vibecoding_standard/config.toml`), then the default; `git config
# standard.auditer` comes after the global file, being machine-wide itself. Strict (rule 32): an
# unknown section or key, a wrong type or value, a key or section given twice, or a setting in the
# wrong file stops the run, every such line named. `--settings` prints what differs from the
# defaults and where it came from; `--setting <section.key>` prints one value (a list space-joined).
STANDARD_GLOBAL=${XDG_CONFIG_HOME:-${HOME:-}/.config}/llm_vibecoding_standard/config.toml
settings() { # settings <sh|list|get> [section.key]
    r=; [ -f standard.toml ] && r=standard.toml
    g=; [ -f "$STANDARD_GLOBAL" ] && g=$STANDARD_GLOBAL
    awk -v mode="$1" -v want="${2:-}" -v repo="$r" -v global="$g" -v gpath="$STANDARD_GLOBAL" \
        -v gitaud="$(git config --path standard.auditer 2>/dev/null)" '
    function err(where, msg) { printf "check: settings: %s: %s\n", where, msg > "/dev/stderr"; bad = 1 }
    function ltrim(s) { sub(/^[ \t]+/, "", s); return s }
    function rest_ok(s) { s = ltrim(s); return s == "" || substr(s, 1, 1) == "#" }
    # A quoted string at the start of s: qval its text, qrest what follows; 0 with perr on a fault.
    function quoted(s,    q, i, c, out) {
        q = substr(s, 1, 1); out = ""
        for (i = 2; i <= length(s); i++) {
            c = substr(s, i, 1)
            if (c == q) { qval = out; qrest = substr(s, i + 1); return 1 }
            if (q == "\"" && c == "\\") {
                i++; c = substr(s, i, 1)
                if (c == "\"" || c == "\\") { out = out c; continue }
                perr = "the escape \\" c " is not read here; write a literal string, '"'"'...'"'"'"; return 0
            }
            out = out c
        }
        perr = "the string has no closing " q " on its line"; return 0
    }
    # The value after `=`: ptype str, int, bool or list (items space-joined), or bad with perr.
    function parse(s,    t, n) {
        s = ltrim(s); ptype = "bad"; pval = ""; perr = ""
        if (s ~ /^("""|'"'''"')/) { perr = "a multi-line string is not read here"; return }
        if (s ~ /^["'"'"']/) {
            if (!quoted(s)) return
            if (!rest_ok(qrest)) { perr = "text after the value: " ltrim(qrest); return }
            ptype = "str"; pval = qval; return
        }
        if (substr(s, 1, 1) == "[") {
            s = ltrim(substr(s, 2)); n = 0
            while (substr(s, 1, 1) != "]") {
                if (s == "" || substr(s, 1, 1) == "#") { perr = "a list stays on one line here, closed by ]"; return }
                if (s !~ /^["'"'"']/) { perr = "a list holds quoted strings only"; return }
                if (!quoted(s)) return
                if (qval == "" || qval ~ /[ \t]/) { perr = "a list item is a path with no space in it"; return }
                pval = n++ ? pval " " qval : qval
                s = ltrim(qrest)
                if (substr(s, 1, 1) == ",") s = ltrim(substr(s, 2))
                else if (substr(s, 1, 1) != "]") { perr = "a comma or ] after each list item"; return }
            }
            if (!rest_ok(substr(s, 2))) { perr = "text after the list: " ltrim(substr(s, 2)); return }
            ptype = "list"; return
        }
        t = s; sub(/[ \t]*(#.*)?$/, "", t)
        if (t == "true" || t == "false") { ptype = "bool"; pval = t; return }
        if (t ~ /^(0|[1-9][0-9]*)$/) { ptype = "int"; pval = t; return }
        perr = "not a value read here: " t " (a quoted string, a whole number, true or false, or a one-line [list])"
    }
    # Does v (parsed as kind) suit key k? Reports at where and returns 0 when not.
    function typed(k, where, kind, v, raw,    w, a) {
        w = TYPE[k]
        if ((w == "int" || w == "bool" || w == "list") ? kind != w : kind != "str") {
            err(where, k " wants " WANT[w] ", not " raw); return 0 }
        if (w == "enum" && index("," ALLOW[k] ",", "," v ",") == 0) {
            a = ALLOW[k]; gsub(/,/, ", ", a); err(where, k " takes one of " a ", not " raw); return 0 }
        if (w == "size" && v !~ /^[0-9]+[KMGT]$/) { err(where, k " wants " WANT[w] ", not " raw); return 0 }
        if (w == "space" && !(v ~ /^[0-9]+[KMGT]$/ || (v ~ /^[0-9]+%$/ && v + 0 <= 100))) {
            err(where, k " wants " WANT[w] ", not " raw); return 0 }
        return 1
    }
    function readfile(path, scope,    line, nr, sec, eq, key, k, where, raw) {
        sec = ""; nr = 0
        while ((getline line < path) > 0) {
            nr++; where = path ":" nr; sub(/\r$/, "", line)
            if (line ~ /^[ \t]*(#.*)?$/) continue
            if (line ~ /^[ \t]*\[/) {
                if (line !~ /^[ \t]*\[[A-Za-z0-9_-]+\][ \t]*(#.*)?$/) {
                    err(where, "a section line is [name], no [[name]] and no dots"); sec = "?"; continue }
                sec = line; sub(/^[ \t]*\[/, "", sec); sub(/\].*/, "", sec)
                if (!(sec in KEYS)) { err(where, "unknown section [" sec "]; the sections are " SECTS); sec = "?"; continue }
                if ((scope, "[" sec) in SEEN) {
                    err(where, "[" sec "] again (line " SEEN[scope, "[" sec] " first)"); sec = "?"; continue }
                SEEN[scope, "[" sec] = nr; continue
            }
            if (line !~ /^[ \t]*[A-Za-z0-9_-]+[ \t]*=/) {
                err(where, "not a setting (key = value), a [section] or a # comment"); continue }
            eq = index(line, "="); key = substr(line, 1, eq - 1); gsub(/[ \t]/, "", key)
            if (sec == "?") continue
            if (sec == "") { err(where, key " stands before any [section]"); continue }
            k = sec "." key
            if (!(k in TYPE)) { err(where, "unknown key " key " in [" sec "]; its keys are " KEYS[sec]); continue }
            if ((scope, k) in SEEN) { err(where, k " set twice (line " SEEN[scope, k] " first)"); continue }
            SEEN[scope, k] = nr
            raw = ltrim(substr(line, eq + 1)); parse(raw)
            if (ptype == "bad") { err(where, k ": " perr); continue }
            if (SCOPE[k] != "both" && SCOPE[k] != scope) {
                err(where, k " belongs in " (SCOPE[k] == "repo" ? "the repo'"'"'s standard.toml (a path in the repo)" \
                    : "the global file " gpath " (a path on this machine)")); continue }
            if (!typed(k, where, ptype, pval, raw)) continue
            if (k == "auditer.path" && substr(pval, 1, 2) == "~/") pval = ENVIRON["HOME"] substr(pval, 2)
            VAL[scope, k] = pval; SRC[scope, k] = where
        }
        close(path)
    }
    function show(k, v,    w, out, i, n, it) {
        w = TYPE[k]
        if (w == "int" || w == "bool") return v
        if (w != "list") return "\"" v "\""
        n = split(v, it, " "); out = ""
        for (i = 1; i <= n; i++) out = out (i > 1 ? ", " : "") "\"" it[i] "\""
        return "[" out "]"
    }
    function shq(s) { gsub(/'"'"'/, "'"'"'\\'"'"''"'"'", s); return "'"'"'" s "'"'"'" }
    BEGIN {
        WANT["int"] = "a whole number"; WANT["bool"] = "true or false"; WANT["str"] = "a quoted string"
        WANT["enum"] = "a quoted string"; WANT["list"] = "a one-line list of quoted paths, [\"a\", \"b\"]"
        WANT["size"] = "a size, \"1G\" (K, M, G or T, 1024-based)"
        WANT["space"] = "a percent of the drive, \"10%\", or a size, \"20G\""
        # key type default (~ empty) scope (both, repo, global) allowed (~ any) old variable (~ none)
        nk = split("docs.width int 128 both ~ STANDARD_WIDTH|docs.typography enum note both note,fail STANDARD_TYPOGRAPHY|" \
            "code.unicode_files list ~ repo ~ STANDARD_CODE_UNICODE|code.fork_base str ~ repo ~ STANDARD_FORK_BASE|" \
            "checks.skip list ~ repo ~ STANDARD_SKIP|checks.not_ids list ~ repo ~ ~|" \
            "commits.email str ~ both ~ STANDARD_COMMIT_EMAIL|" \
            "commits.tier1_files int 3 both ~ STANDARD_TIER1_FILES|commits.tier1_lines int 50 both ~ STANDARD_TIER1_LINES|" \
            "close.open_questions enum all both all,owner,count,off ~|close.tasks_delta bool true both ~ ~|" \
            "close.progress bool true both ~ ~|close.todo_human bool true both ~ ~|close.docs_touched bool true both ~ ~|" \
            "close.next_spike bool true both ~ ~|close.commits enum list both list,count,off ~|" \
            "close.failures bool true both ~ ~|close.estimates enum steps both steps,total,off ~|" \
            "disk_free.note_below space 10% both ~ ~|leftovers.report_over size 1G both ~ ~|" \
            "tmpfs.note_over space 80% both ~ ~|tmpfs.scratchpad_over size 1G both ~ ~|auditer.path str ~ global ~ ~", row, "|")
        for (i = 1; i <= nk; i++) {
            split(row[i], f, " "); k = f[1]; ORDER[i] = k; TYPE[k] = f[2]; DEF[k] = f[3] == "~" ? "" : f[3]
            SCOPE[k] = f[4]; ALLOW[k] = f[5]; OLD[k] = f[6] == "~" ? "" : f[6]
            sec = k; sub(/\..*/, "", sec); key = k; sub(/^[^.]*\./, "", key)
            if (!(sec in KEYS)) SECTS = SECTS (SECTS == "" ? "" : ", ") sec
            KEYS[sec] = (sec in KEYS) ? KEYS[sec] ", " key : key
        }
        if (global != "") readfile(global, "global")
        if (repo != "") readfile(repo, "repo")
        for (i = 1; i <= nk; i++) {
            k = ORDER[i]; v = OLD[k] == "" ? "" : ENVIRON[OLD[k]]
            # make keeps the blanks before a trailing comment in a value (`:= 92  # narrow`); 2.21.0 read
            # them as 92 (2.22.0 fleet run: one such width), so they are trimmed here.
            gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (v == "") continue
            if (TYPE[k] == "list") { gsub(/[ \t]+/, " ", v); v = ltrim(v); sub(/ $/, "", v); kind = "list" }
            else if (TYPE[k] == "int") kind = v ~ /^(0|[1-9][0-9]*)$/ ? "int" : "str"
            else kind = "str"
            if (!typed(k, OLD[k], kind, v, "\"" v "\"")) continue
            VAL["old", k] = v; SRC["old", k] = OLD[k] ", an old variable"
            oldused = oldused (oldused == "" ? "" : ", ") OLD[k] " (" k ")"
        }
        if (bad) exit 2
        if (mode == "get" && !(want in TYPE)) { err("--setting", "unknown setting \"" want "\""); exit 2 }
        for (i = 1; i <= nk; i++) {
            k = ORDER[i]
            if (("repo", k) in VAL) { v = VAL["repo", k]; s = SRC["repo", k] }
            else if (("old", k) in VAL) { v = VAL["old", k]; s = SRC["old", k] }
            else if (("global", k) in VAL) { v = VAL["global", k]; s = SRC["global", k] }
            else if (k == "auditer.path" && gitaud != "") {
                v = gitaud; s = "git config standard.auditer, the old place"; oldgit = 1 }
            else { v = DEF[k]; s = "" }
            FIN[k] = v; FSRC[k] = s
        }
        if (mode == "get") { print FIN[want]; exit 0 }
        if (mode == "sh") {
            for (i = 1; i <= nk; i++) { k = ORDER[i]; n = k; gsub(/\./, "_", n); print "S_" n "=" shq(FIN[k]) }
            print "S_old_used=" shq(oldused); print "S_old_git=" (oldgit ? 1 : 0); exit 0
        }
        # A conditional in a print or printf argument list goes in parentheses: the one-true-awk (macOS
        # /usr/bin/awk) does not parse `a == b ? x : y` there (2.24.0.1, two adopters on macOS).
        printf "settings: %s; %s\n", (repo == "" ? "no standard.toml here" : "read standard.toml"), \
            (global == "" ? "no global file (" gpath ")" : "read " global)
        for (i = 1; i <= nk; i++) {
            k = ORDER[i]
            if (FSRC[k] != "" && FIN[k] != DEF[k]) { print "settings: " k " = " show(k, FIN[k]) " (" FSRC[k] ")"; c++ }
        }
        print "settings: " (c ? c (c == 1 ? " differs" : " differ") " from the default, the rest at it" \
            : "every setting at its default") \
            " (README \"Settings\")"
        if (oldused != "") print "settings: old variables to move into standard.toml: " oldused
        if (oldgit) print "settings: git config standard.auditer is the old place: [auditer] path in " gpath
    }'
}
case "${1:-}" in
    --settings) settings list || exit 1; exit 0 ;;
    --setting) settings get "${2:-}" || exit 1; exit 0 ;;
esac
settings=$(settings sh) || exit 1
eval "$settings"
WIDTH=$S_docs_width
TYPO=$S_docs_typography

# --progress (rule 36, 2.20.0): how far the project is, from TASKS.md, DESIGN.md's open questions
# and scope ladder, TODO_human.md and the git tags; printed before any check runs, writes nothing,
# exit 0 (1 without TASKS.md). Each T-nnn is read once, its last row winning, as check 18 reads it.
# Classes: done; open (open, next, and a wait whose every target is done); waiting (waits on,
# parked, handed off); left out (superseded, dropped); any other word is unread: listed with its
# rows, counted as not done, never guessed. Size weight S 1, M 4, L 8; any other size counts as M
# and is listed. A `##` heading saying `(outside the total` keeps its own line and stays out of
# the total. Waiting is counted by the kind of id named, a row naming two kinds in each. Not in
# TASKS yet: an open Q-n or O-n that no TASKS line or TODO_human.md item cites (an owner item holds
# it), a scope-ladder `vX.Y` that no tag reaches (a tag reaches every step at or below it) and TASKS
# never names. Walkthroughs (rule 38, 2.21.0): DESIGN.md's `| W-n | <status> |` rows, counted passed,
# ready to walk (`ready`, `walking H-n`, or a wait whose every T-nnn and H-n is done) and waiting;
# any other word is unread and listed.
if [ "${1:-}" = --progress ]; then
    # The close block's settings (2.22.0, [close], [leftovers], [tmpfs]), first so that a repo
    # without TASKS.md shows them too; the `Progress:` line stays the last.
    off=""
    for k in tasks_delta progress todo_human docs_touched next_spike failures; do
        eval "v=\$S_close_$k"; [ "$v" = false ] && off="$off${off:+, }$k"
    done
    printf 'close: open_questions %s, commits %s, estimates %s, %s; %s %s, %s %s\n' "$S_close_open_questions" \
        "$S_close_commits" "$S_close_estimates" "$([ -n "$off" ] && echo "lines off: $off" || echo "every other line on")" \
        "report leftovers over" "$S_leftovers_report_over" "a scratchpad over" "$S_tmpfs_scratchpad_over"
    [ -f TASKS.md ] || { echo "progress: no TASKS.md here, nothing to measure" >&2; exit 1; }
    set -- TASKS.md; design=no
    [ -f DESIGN.md ] && { set -- DESIGN.md "$@"; design=yes; }
    [ -f TODO_human.md ] && set -- "$@" TODO_human.md
    tags=$(git tag -l 'v[0-9]*' 2>/dev/null | tr '\n' ' ')
    awk -F'|' -v one="$WAIT_ONE" -v h_now=" $(h_items) " -v tags=" $tags " -v design="$design" '
        function pct(a, b) { return b ? int(100 * a / b) : 0 }
        function add(list, x) { return list == "" ? x : list ", " x }
        function part(line, n, what) { return n ? line ", " n " " what : line }
        BEGIN {
            ok = "^waits on " one "(, " one ")*( [(].*|; .*)?$"
            w["S"] = 1; w["M"] = 4; w["L"] = 8; top = -1
            n = split(tags, tg, " ")
            for (i = 1; i <= n; i++) {
                tv = tg[i]; sub(/^v/, "", tv); split(tv, p, "."); v = p[1] * 10000 + p[2]; if (v > top) top = v }
            nk = split("owner items (H-n)|open questions (Q-n)|design questions (O-n)|rows here (T-nnn)|" \
                "other repos|upstream|parked|handed off|unreadable", kname, "|")
        }
        FILENAME == "TODO_human.md" {
            line = $0
            while (match(line, /(^|[^:A-Za-z0-9_-])[QO]-[0-9]+/)) {
                s = substr(line, RSTART, RLENGTH); sub(/^[^QO]/, "", s); qcited[s] = 1
                line = substr(line, RSTART + RLENGTH) }
            next
        }
        FILENAME == "DESIGN.md" {
            if ($0 ~ /^## /) { ladder = ($0 ~ /^## +Scope ladder/); next }
            if ($2 ~ /^ *W-[0-9]+ *$/) {
                x = $2; gsub(/ /, "", x); s = $3; gsub(/^ +| +$/, "", s)
                if (!(x in wstat)) worder[++nwk] = x
                wstat[x] = s; next }
            if (ladder) {
                line = $0
                while (match(line, /(^|[^0-9A-Za-z.])v[0-9]+[.][0-9]+/)) {
                    s = substr(line, RSTART, RLENGTH); sub(/^[^v]/, "", s)
                    if (!(s in step)) { step[s] = 1; sorder[++ns] = s }
                    line = substr(line, RSTART + RLENGTH) }
            }
            if (match($0, /^(- *|[|] *|#+ *)?([*][*])?[QO]-[0-9]+([*][*])?([^0-9]|$)/)) {
                m = substr($0, RSTART, RLENGTH); match(m, /[QO]-[0-9]+/); q = substr(m, RSTART, RLENGTH)
                if (!(q in qseen)) { qseen[q] = 1; if ($0 !~ /RESOLVED|CLOSED/) { qopen[q] = 1; qorder[++nq] = q } }
            }
            next
        }
        {
            line = $0
            while (match(line, /(^|[^:A-Za-z0-9_-])[QO]-[0-9]+/)) {
                s = substr(line, RSTART, RLENGTH); sub(/^[^QO]/, "", s); qcited[s] = 1
                line = substr(line, RSTART + RLENGTH) }
            line = $0
            while (match(line, /v[0-9]+[.][0-9]+/)) {
                scited[substr(line, RSTART, RLENGTH)] = 1; line = substr(line, RSTART + RLENGTH) }
        }
        /^## / { head = substr($0, 4); sub(/ +$/, "", head); next }
        $2 ~ /^ *T-[0-9]+ *$/ {
            id = $2; gsub(/ /, "", id); st = $3; gsub(/^ +| +$/, "", st); sz = toupper($4); gsub(/^ +| +$/, "", sz)
            if (!(id in rstat)) rorder[++nr] = id
            rhead[id] = head == "" ? "(before any heading)" : head; rstat[id] = st; rsize[id] = sz
        }
        END {
            for (i = 1; i <= nr; i++) {
                id = rorder[i]; h = rhead[id]; st = rstat[id]; low = tolower(st)
                word = low; sub(/[^a-z].*$/, "", word)
                if (!(h in hseen)) { hseen[h] = 1; horder[++nh] = h; if (h ~ /[(]outside the total/) nout++ }
                out = (h ~ /[(]outside the total/)
                if (word == "done") cls = "done"
                else if (word == "open" || word == "next") cls = "open"
                else if (low ~ /^waits on / || word == "parked" || word == "handed") cls = "wait"
                else if (word == "superseded" || word == "dropped") continue
                else cls = "unread"
                split("", kset); was = 0
                if (cls == "wait") {
                    if (word == "parked") kset["parked"] = 1
                    else if (word == "handed") kset["handed off"] = 1
                    else if (st !~ ok) kset["unreadable"] = 1
                    else {
                        ids = substr(st, 10); cut = index(ids, " ("); c2 = index(ids, "; ")
                        if (c2 && (!cut || c2 < cut)) cut = c2
                        if (cut) ids = substr(ids, 1, cut - 1)
                        k = split(ids, t, ", "); pending = 0
                        for (j = 1; j <= k; j++) {
                            x = t[j]
                            if (x ~ /^upstream /) { kset["upstream"] = 1; pending++ }
                            else if (x ~ /:/) { kset["other repos"] = 1; pending++ }
                            else if (x ~ /^H-/) { kset["owner items (H-n)"] = 1; if (index(h_now, " " x " ")) pending++ }
                            else if (x ~ /^[QO]-/) {
                                kset[x ~ /^Q/ ? "open questions (Q-n)" : "design questions (O-n)"] = 1
                                if (!(x in qseen) || (x in qopen)) pending++ }
                            else { kset["rows here (T-nnn)"] = 1; if (!(x in rstat) || tolower(rstat[x]) !~ /^done/) pending++ }
                        }
                        if (!pending) { cls = "open"; was = 1 }
                    }
                }
                wt = (rsize[id] in w) ? w[rsize[id]] : 4
                hn[h]++; hwt[h] += wt
                if (cls == "done") { hd[h]++; hwd[h] += wt } else if (cls == "open") ho[h]++
                else if (cls == "wait") hw[h]++; else hu[h]++
                if (cls == "unread") { u = word == "" ? "(blank)" : word; if (!(u in ucount)) uorder[++nu] = u
                    ucount[u]++; ulist[u] = add(ulist[u], id) }
                if (out) continue
                T++; WT += wt
                if (cls == "done") { D++; WD += wt } else if (cls == "open") { O++; R += was }
                else if (cls == "wait") { W++; for (x in kset) kc[x]++ } else U++
                if (!(rsize[id] in w)) { z = rsize[id] == "" ? "(blank)" : rsize[id]; if (!(z in odd)) zorder[++nz] = z
                    odd[z]++; NZ++ }
            }
            for (i = 1; i <= nh; i++) {
                h = horder[i]; if (!hn[h]) continue
                line = sprintf("progress: ## %s: %d of %d done, %d%% by size", h, hd[h], hn[h], pct(hwd[h], hwt[h]))
                line = part(line, ho[h], "open"); line = part(line, hw[h], "waiting"); print part(line, hu[h], "unread")
            }
            if (W) { line = ""; for (i = 1; i <= nk; i++) if (kc[kname[i]]) line = add(line, kname[i] " " kc[kname[i]])
                print "progress: waiting on: " line }
            if (nu) { line = ""
                for (i = 1; i <= nu; i++) line = add(line, uorder[i] " " ucount[uorder[i]] " (" ulist[uorder[i]] ")")
                print "progress: unread status, counted as not done: " line }
            if (NZ) { line = ""; for (i = 1; i <= nz; i++) line = add(line, zorder[i] " " odd[zorder[i]])
                print "progress: size read as M: " NZ " rows (" line ")" }
            if (design == "no") print "progress: no DESIGN.md: open questions and the scope ladder are not read"
            else {
                ql = ""; sl = ""
                for (i = 1; i <= nq; i++) if (!(qorder[i] in qcited)) { ql = add(ql, qorder[i]); X++ }
                for (i = 1; i <= ns; i++) {
                    s = sorder[i]; split(substr(s, 2), p, "."); if (p[1] * 10000 + p[2] <= top || (s in scited)) continue
                    sl = add(sl, s); X++ }
                if (X) {
                    line = ql == "" ? "" : ql " (open, cited nowhere in TASKS)"
                    if (sl != "") line = (line == "" ? "" : line "; ") sl " (scope ladder, no tag, not named in TASKS)"
                    print "progress: not in TASKS yet: " line }
            }
            for (i = 1; i <= nwk; i++) {
                x = worder[i]; s = wstat[x]; low = tolower(s)
                if (low ~ /^passed/) wp++
                else if (low ~ /^(ready|walking)/) wr++
                else if (low ~ /^(waits on|failed)/) {
                    c = index(low, "waits on "); pend = c ? 0 : 1; ids = c ? substr(s, c + 9) : ""
                    cut = index(ids, " ("); c2 = index(ids, "; "); if (c2 && (!cut || c2 < cut)) cut = c2
                    if (cut) ids = substr(ids, 1, cut - 1)
                    k = split(ids, t, ", ")
                    for (j = 1; j <= k; j++) {
                        y = t[j]
                        if (y ~ /^H-[0-9]+$/) { if (index(h_now, " " y " ")) pend++ }
                        else if (y !~ /^T-[0-9]+$/ || !(y in rstat) || tolower(rstat[y]) !~ /^done/) pend++
                    }
                    if (pend || !k) ww++; else wr++
                } else { wu++; wul = add(wul, x) }
            }
            if (nwk) { line = sprintf("progress: walkthroughs: %d of %d passed, %d ready to walk, %d waiting", wp, nwk, wr, ww)
                print part(line, wu, "unread") (wu ? " (" wul ")" : "") }
            if (!T) { print "Progress: no rows to measure in TASKS.md"; exit }
            line = sprintf("Progress: %d of %d rows done (%d%%), %d%% by size; %d open", D, T, pct(D, T), pct(WD, WT), O)
            if (R) line = line " (" R " whose wait is over)"
            line = part(line ", " (W + 0) " waiting", U, "unread")   # always both counts (2.21.0)
            if (nout) line = line "; " nout " heading" (nout > 1 ? "s" : "") " outside the total"
            if (design == "yes") line = line "; " (X ? X : "no") " design item" (X == 1 ? "" : "s") " without a row"
            if (nwk) line = line "; walkthroughs " (wp + 0) " of " nwk " passed"
            print line
        }' "$@"
    exit 0
fi

# Settings still in an old place (2.22.0): a STANDARD_* variable (a build-file line, or a hook installed
# before 2.22.0, which passes the defaults it was installed with), or `git config standard.auditer`.
[ -n "$S_old_used" ] && printf 'check: note: old variables set: %s; %s\n' "$S_old_used" \
    'standard.toml replaces them: move each value there, delete the lines, reinstall the hooks (README "Settings")'
[ "$S_old_git" = 1 ] && printf 'check: note: %s %s, then git config --global --unset standard.auditer\n' \
    'git config standard.auditer is the old place of the audit checkout: set [auditer] path in' "$STANDARD_GLOBAL"

# Space (rule 35, 2.22.0): free space on the drive that holds the repo below [disk_free] note_below, and
# /tmp held in memory (tmpfs; skipped when /tmp is on disk) used past [tmpfs] note_over, are notes, never
# failures. A threshold is a percent of the drive or a size, 1024-based. One df each, under a millisecond.
space_note() { # space_note <dir> <threshold> <free|used> <what> <setting>
    df -Pk "$1" 2>/dev/null | awk -v t="$2" -v m="$3" -v what="$4" -v key="$5" '
        function kb(s,    u) { u = substr(s, length(s)); s = substr(s, 1, length(s) - 1)
            return s * (u == "K" ? 1 : u == "M" ? 1024 : u == "G" ? 1048576 : 1073741824) }
        function hs(k) { return k >= 1073741824 ? sprintf("%.1fT", k / 1073741824) \
            : k >= 1048576 ? sprintf("%.1fG", k / 1048576) : sprintf("%.0fM", k / 1024) }
        NR == 2 && $2 > 0 {
            v = m == "free" ? $4 : $3; lim = t ~ /%$/ ? $2 * (t + 0) / 100 : kb(t)
            if (m == "free" ? v < lim : v > lim)
                printf "check: note: %s: %s %s of %s (%d%%), %s %s \"%s\"\n", what, hs(v), m, hs($2), \
                    100 * v / $2, (m == "free" ? "below" : "over"), key, t }' \
        || fail "the space note's awk failed on $1 (above); the note was not given"
}
space_note . "$S_disk_free_note_below" free "the drive of this repo" "[disk_free] note_below"
if [ -r /proc/mounts ] && awk '$2 == "/tmp" && $3 == "tmpfs" { f = 1 } END { exit !f }' /proc/mounts; then
    space_note /tmp "$S_tmpfs_note_over" used "/tmp, held in memory" "[tmpfs] note_over"
fi

# [checks] skip (repo-relative paths; STANDARD_SKIP before 2.22.0): docs and code files this check never
# reads. Only for files the owner does not own: an upstream readme in a fork, a vendored tree
# (README section "Adopting in a FORK"). A trailing slash is a directory prefix
# (`vendor/eframe/`); globs are still rejected. Strict: an entry that is a pattern, names an
# artifact of this standard, or matches no file the check reads fails. Skipped docs are
# printed; skipped code files are counted (2.2.0, from an adopter's handoff).
protected() {
    case "$1" in
        DESIGN.md|TASKS.md|TODO_human.md|JOURNAL.md|POSTMORTEM.md|CLAUDE.md) return 0 ;;
        RESEARCH_*.md) return 0 ;;
        docs/journal/*|spikes/*|standard.mk|standard.just|scripts/check-standard.sh|scripts/commit-msg.sh) return 0 ;;
    esac
    return 1
}
SKIP=""
set -f
for s in $S_checks_skip; do
    s=${s#./}
    case "$s" in
        *[*?[]*) fail "checks.skip takes plain paths, not patterns: $s"; continue ;;
    esac
    if protected "$s"; then
        fail "checks.skip names $s, an artifact of this standard; it is still checked"
    else
        SKIP="$SKIP $s"
    fi
done
CODEU=""
set -f
for u in $S_code_unicode_files; do
    u=${u#./}
    case "$u" in
        *[*?[]*) fail "code.unicode_files takes plain file paths, not patterns: $u"; continue ;;
    esac
    [ -f "$u" ] || { fail "code.unicode_files names $u, which is not a file"; continue; }
    CODEU="$CODEU $u"
done
set +f
listed_unicode() {
    for u in $CODEU; do [ "${1#./}" = "$u" ] && return 0; done
    return 1
}
skipped() {
    for s in $SKIP; do
        case "$s" in
            */) case "${1#./}" in "$s"*) return 0 ;; esac ;;
            *) [ "${1#./}" = "$s" ] && return 0 ;;
        esac
    done
    return 1
}
# which SKIP entry matched a path (for the "matched nothing" validation after check 9)
skip_entry() {
    for s in $SKIP; do
        case "$s" in
            */) case "${1#./}" in "$s"*) printf '%s' "$s"; return ;; esac ;;
            *) [ "${1#./}" = "$s" ] && { printf '%s' "$s"; return; } ;;
        esac
    done
}

# Files under the standard: root docs, journal, spikes, the two shipped helpers. Inside a
# git work tree, gitignored files are skipped: a scratch note (todo.now.md) is not a
# project doc. New, not-yet-added files ARE checked - `make check` runs before the commit
# that adds them (1.1.0 checked tracked files only and let a new journal entry through).
ignored() { git check-ignore -q -- "$1" 2>/dev/null; }
in_git=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && in_git=1
docs=""
matched=$(mktemp)
for f in ./*.md docs/journal/*.md spikes/README.md spikes/*/*.md standard.mk \
         standard.just scripts/check-standard.sh; do
    [ -f "$f" ] || continue
    case "$f" in ./*_handoff.md) continue ;; esac
    [ "$in_git" -eq 1 ] && ignored "$f" && continue
    if skipped "$f"; then
        skip "${f#./} (checks.skip)"
        skip_entry "$f" >> "$matched"; echo >> "$matched"
        continue
    fi
    docs="$docs $f"
done

# 1. Docs: typography notes and prose width. Non-ASCII in docs is allowed (place names,
# degree signs, the content's own symbols). Em/en dashes, smart quotes, ellipsis and emoji
# are discouraged: counted per file and printed as a note. [docs] typography = "fail" makes
# each such line a failure instead (2.8.0, an adopter whose owner ruled dashes out needs
# the hook to hold it); lines inside fenced code blocks are exempt, a box-drawn mockup is
# not prose. Width: two kinds of line cannot be wrapped and are exempt: markdown table
# rows, and lines holding one unbreakable token of 60+ characters (URLs, `[path:line]`).
for f in $docs; do
    if [ "$TYPO" = fail ]; then
        LC_ALL=C awk -v f="$f" '
            /^[ \t]*(```|~~~)/ { fence = !fence; next }
            fence { next }
            /\342\200[\223\224]/ || /\342\200[\230-\235]/ || /\342\200\246/ || /\360\237[\214-\253]/ || /\342[\230-\236]/ {
                printf "%s:%d: typography (dash, smart quote, ellipsis or emoji)\n", f, FNR; bad = 1 }
            END { exit bad }' "$f" || fail "typography in ${f#./} (above); [docs] typography is fail"
    fi
    t=$(LC_ALL=C awk '
        /\342\200[\223\224]/ { d++ }
        /\342\200[\230-\235]/ { q++ }
        /\342\200\246/ { e++ }
        /\360\237[\214-\253]/ || /\342[\230-\236]/ { m++ }
        END { if (d + q + e + m) printf "%d dash, %d quote, %d ellipsis, %d emoji lines", d, q, e, m }' "$f")
    [ -n "$t" ] && printf 'check: note: typography in %s: %s\n' "${f#./}" "$t"
    [ "$WIDTH" -eq 0 ] && continue
    # The standard's own helpers are wrapped at 128 upstream; a narrower house width is the
    # project's rule, not theirs (2.6.0, an adopter's handoff: width 92 failed on them, unfixable).
    case "$f" in standard.mk|standard.just|scripts/check-standard.sh) continue ;; esac
    awk -v w="$WIDTH" -v f="$f" '
        length <= w { next }
        /^[ \t]*\|/ { next }
        { for (i = 1; i <= NF; i++) if (length($i) >= 60) next }
        { printf "%s:%d: %d cols\n", f, FNR, length; bad = 1 }
        END { exit bad }' \
        "$f" || fail "lines over $WIDTH cols in $f (above)"
done

# 0. A pending handoff is applied first: a note with its age, never a failure (2.16.2). A
# failure was cleared by moving or deleting the file (2.10.0, an adopter parked one outside
# its repo; 2.16.1, an adopter deleted an unapplied one) and blocked unrelated commits.
for h in ./*_handoff.md; do
    [ -f "$h" ] || continue
    days=0; for d in 1 2 3 7 14 30; do [ -n "$(find "$h" -mtime +$((d - 1)) 2>/dev/null)" ] && days=$d; done
    case $days in 0) age="under a day" ;; 1) age="1 day" ;; *) age="$days days or more" ;; esac
    printf 'check: note: %s pending %s: apply it first; never delete it unapplied (rule 24)\n' "${h#./}" "$age"
done

# 2. CLAUDE.md carries the standard version stamp.
if [ -f CLAUDE.md ]; then
    grep -q '^Standard: llm_vibecoding_standard v[0-9]' CLAUDE.md \
        || fail "CLAUDE.md lacks 'Standard: llm_vibecoding_standard vX.Y.Z' line"
else skip "CLAUDE.md absent"; fi

# 3. TASKS 'done NNNN' -> docs/journal/NNNN-*.md exists. Four digits standing alone only: a tier 1
# row cites its commit (`done 8822658`), which is no journal 8822 (2.17.0, an adopter's request).
if [ -f TASKS.md ]; then
    for n in $(awk '{ s = $0
            while (match(s, /done [0-9][0-9][0-9][0-9]/)) {
                if (substr(s, RSTART + RLENGTH, 1) !~ /[0-9A-Za-z]/) print substr(s, RSTART + 5, 4)
                s = substr(s, RSTART + RLENGTH) } }' TASKS.md | sort -u)
    do
        ls docs/journal/"$n"-*.md >/dev/null 2>&1 \
            || fail "TASKS says done $n, no docs/journal/$n-*.md"
    done
else skip "TASKS.md absent"; fi

# 15. A task marked done while its owner run is still queued: a note on a TASKS row 'done
# NNNN' that cites an H-n still listed in TODO_human.md (rule 2: the real run is part of
# done; 2.10.0, an adopter's audit found nothing read the queue).
if [ -f TASKS.md ] && [ -f TODO_human.md ]; then
    grep -E '^[|] *T-[0-9]+ *[|] *done [0-9]{4}' TASKS.md | while IFS= read -r row; do
        t=$(printf '%s\n' "$row" | grep -o 'T-[0-9]*' | head -n 1)
        for h in $(printf '%s\n' "$row" | grep -o -w 'H-[0-9]*' | sort -u); do
            grep -q "[*][*]${h}[*][*]" TODO_human.md \
                && printf 'check: note: TASKS %s is done but cites %s, still open in TODO_human.md (rule 2)\n' "$t" "$h"
        done
    done
fi

# 4. Journal files and JOURNAL.md index agree (rows with a real date only).
if [ -f JOURNAL.md ]; then
    for f in docs/journal/[0-9]*.md; do
        [ -f "$f" ] || continue
        n=$(basename "$f" | cut -c1-4)
        grep -q "^| $n " JOURNAL.md || fail "$f not listed in JOURNAL.md"
    done
    for n in $(grep -o '^| [0-9][0-9][0-9][0-9] | [0-9]' JOURNAL.md | awk '{print $2}'); do
        ls docs/journal/"$n"-*.md >/dev/null 2>&1 \
            || fail "JOURNAL.md lists $n, no docs/journal/$n-*.md"
    done
else skip "JOURNAL.md absent"; fi

# 5. Every D-nnn cited outside DESIGN exists as a ledger row in DESIGN. Another repo's
# decision is cited as `<repo>:D-nnn` and skipped: the id must not follow a colon or a
# word character. Defect ids (`Dn`, no hyphen) never match.
if [ -f DESIGN.md ]; then
    cited=""
    for f in docs/journal/[0-9]*.md POSTMORTEM.md TASKS.md spikes/*/RESULTS.md; do
        [ -f "$f" ] && cited="$cited $f"
    done
    if [ -n "$cited" ]; then
        # shellcheck disable=SC2086
        for id in $(grep -ohE '(^|[^[:alnum:]_:])D-[0-9]{2,}' $cited \
                    | grep -oE 'D-[0-9]+' | sort -u); do
            grep -q "^| $id |" DESIGN.md \
                || fail "$id cited but not in DESIGN decisions ledger"
        done
    fi
else skip "DESIGN.md absent"; fi

# checks.not_ids (2.24.0.1, an adopter's handoff): strings shaped like a B-n or W-n that are none, such as
# a CPU's model number ("Xeon W-2145"); checks 5b and 21 skip them. Strict like checks.skip: an entry of
# another shape fails here, one that no file of 5b or 21 cites fails after check 21.
NOTIDS=""
set -f
for e in $S_checks_not_ids; do
    case "$e" in
        [BW]-*[!0-9]*|[BW]-) fail "checks.not_ids takes B-n or W-n ids, not $e"; continue ;;
        [BW]-*) NOTIDS="$NOTIDS $e" ;;
        *) fail "checks.not_ids takes B-n or W-n ids, not $e"; continue ;;
    esac
done
set +f
not_ids() { awk -v skip=" $NOTIDS " 'index(skip, " " $0 " ") == 0'; }

# 5b. Every B-n (a benchmark, rule 16) cited in the same files has a `| B-n |` row in a doc
# with a "Benchmarks by id" heading. `<repo>:B-n` and another document's `<prefix>:B-n`
# are skipped, and so is a B-n inside a longer id (`PK-B-000`) (2.15.0, from an adopter's
# request; owner, 2026-10-20), and so is an entry of checks.not_ids.
bcited=""
for f in docs/journal/[0-9]*.md POSTMORTEM.md TASKS.md spikes/*/RESULTS.md; do
    [ -f "$f" ] && bcited="$bcited $f"
done
# shellcheck disable=SC2086
bids=$([ -n "$bcited" ] && grep -ohE '(^|[^[:alnum:]_:-])B-[0-9]+' $bcited | grep -oE 'B-[0-9]+' | sort -u | not_ids)
if [ -n "$bids" ]; then
    bdocs=$(if [ "$in_git" -eq 1 ]; then git ls-files '*.md'; else find . -xdev -name '*.md' ! -path './.git/*' \
        | sed 's|^\./||'; fi | while IFS= read -r f; do
            [ -f "$f" ] && grep -qE '^#{1,6} Benchmarks by id' "$f" && printf '%s\n' "$f"; done)
    if [ -z "$bdocs" ]; then
        fail "$(echo $bids | tr ' ' ',') cited but no doc has a \"Benchmarks by id\" table (rule 16)"
    else
        for id in $bids; do
            # shellcheck disable=SC2086
            grep -qE "^\| *$id *\|" $bdocs || fail "$id cited but not in the Benchmarks by id table ($bdocs)"
        done
    fi
fi

# 6. Risk register spikes appear in spikes/README.md; started spikes have RUN.md. A spike id is
# `S` digits and an optional lowercase letter suffix, a split spike (2.16.6, an adopter's request).
if [ -f DESIGN.md ] && [ -f spikes/README.md ]; then
    grep -q '^## .*Risk register' DESIGN.md \
        || skip "DESIGN.md has no '## ... Risk register' heading; check 6 reads no risk"
    for id in $(awk '/^## .*Risk register/{on=1; next} /^## /{on=0} on' DESIGN.md \
                | grep -ow 'S[0-9][0-9]*[a-z]*' | sort -u); do
        grep -qw "$id" spikes/README.md \
            || fail "risk register names $id, spikes/README.md does not"
    done
    for id in $(grep '^| S[0-9][0-9]*[a-z]* |' spikes/README.md | grep -v 'not started' \
                | awk -F'|' '{ gsub(/ /, "", $2); print $2 }'); do
        grep -lq "^# $id - " spikes/*/RUN.md 2>/dev/null \
            || fail "$id started (spikes/README.md), no spikes/*/RUN.md titled '# $id - '"
    done
elif [ -f DESIGN.md ]; then skip "spikes/README.md absent"; fi

# 7. A spike that ran has a filled verdict: RUN.md present means RESULTS.md exists and opens
# with `Verdict: PASS` or `Verdict: FAIL` (2.3.0: 25 spike dirs without a verdict, survey).
for sd in spikes/*/; do
    [ -d "$sd" ] || continue
    [ -f "$sd/RUN.md" ] || [ -f "$sd/RESULTS.md" ] || continue
    f="$sd/RESULTS.md"
    if [ ! -f "$f" ]; then
        # Status `ready` in spikes/README.md: RUN.md written for the owner (rule 4), not run yet
        # (2.6.0, an adopter's request: a placeholder verdict would be a false record).
        # Status `running`: a spike that runs for weeks has no verdict yet; a note with RUN.md's age
        # (2.17.0, an adopter's month-long spike; an abandoned one is still seen).
        id=$(sed -n 's/^# \(S[0-9][0-9]*[a-z]*\) - .*/\1/p' "$sd/RUN.md" | head -n 1)
        if [ -n "$id" ] && [ -f spikes/README.md ] && grep -q "^| $id | ready" spikes/README.md; then continue; fi
        if [ -n "$id" ] && [ -f spikes/README.md ] && grep -q "^| $id | running" spikes/README.md; then
            t=$(git log --diff-filter=A --format=%ct -- "$sd/RUN.md" 2>/dev/null | tail -n 1)
            if [ -n "$t" ]; then age="$(( ($(date +%s) - t) / 86400 )) days since RUN.md was first committed"
            else age="RUN.md not committed yet"; fi
            printf 'check: note: %s: %s running, %s; RESULTS.md with its verdict closes it\n' "${sd%/}" "$id" "$age"
            continue
        fi
        fail "${sd%/}: RUN.md present, no RESULTS.md (verdict not written; status 'ready' or 'running' if not run yet)"
        continue
    fi
    v=$(grep -m1 'Verdict:' "$f")
    case "$v" in
        *"PASS / FAIL"*|"") fail "$f has no filled 'Verdict: PASS|FAIL' line" ;;
        *PASS*|*FAIL*) ;;
        *) fail "$f Verdict line is neither PASS nor FAIL: $v" ;;
    esac
done

# 8. CLAUDE.md carries no template placeholders. Exact phrases from templates/CLAUDE.md
# only; DESIGN's `TO FILL` is legal (owner input pending by design).
if [ -f CLAUDE.md ]; then
    if grep -nF -e '<Project>' -e '<test command>' -e 'Reason: <' -e '<the dead direction' \
            -e '<Project-specific invariant>' -e 'v<STANDARD_VERSION>' -e '<...>' CLAUDE.md; then
        fail "CLAUDE.md still carries template placeholders (above); fill or delete them"
    fi
fi

# 9. Code is ASCII. Tracked source files (git ls-files; outside git: find -xdev), picked by
# extension or by a shebang on an extensionless file; docs/, *.md and checks.skip paths
# excluded. A byte class in awk, not `grep '[^[:print:]]'`: ugrep installed as grep
# matches no UTF-8 byte with that class, so the 1.x check could never fail (found in an adopter, 2.0.0).
# Config files count as code, and a template is read as the file it becomes: a trailing
# .example, .sample, .in or .dist is dropped before the match (2.14.0: an adopter's
# config.env.example, installed as its /etc config, carried 23 non-ASCII lines unseen).
code_ext='\.(c|h|cc|cpp|hpp|rs|go|py|sh|bash|mk|toml|json|ya?ml|js|ts|gd|cs|java|kt|zig|lua|sql|html|css|just|'
code_ext=$code_ext'env|ini|cfg|conf|service)$'
list=$(mktemp) && out=$(mktemp) && umatched=$(mktemp)
if [ "$in_git" -eq 1 ]; then git ls-files; else find . -xdev -type f ! -path './.git/*' | sed 's|^\./||'; fi \
| while IFS= read -r f; do
    [ -f "$f" ] || continue
    case "$f" in docs/*|*.md) continue ;; esac
    if skipped "$f"; then skip_entry "$f" >> "$matched"; echo >> "$matched"; continue; fi
    if listed_unicode "$f"; then printf '%s\n' "$f" >> "$umatched"; continue; fi
    # Binary files are not code: a NUL byte in the first KiB skips the file (an adopter's MPEG-TS
    # fixtures end in .ts and read as TypeScript, 1,258 "non-ASCII lines"). Bytes, never characters: in a
    # UTF-8 locale BSD tr stops at a byte that is not UTF-8, and a Latin-1 text file read as binary (2.24.0.1).
    if [ "$(head -c 1024 "$f" | LC_ALL=C tr -d '\000' | LC_ALL=C wc -c)" -ne "$(head -c 1024 "$f" | LC_ALL=C wc -c)" ]
    then continue; fi
    b=${f##*/}
    if printf '%s' "$f" | sed -E 's/\.(example|sample|in|dist)$//' | grep -qE "$code_ext"; then printf '%s\n' "$f"
    elif [ "$b" = Makefile ] || [ "$b" = justfile ] || [ "$b" = Justfile ]; then printf '%s\n' "$f"
    elif [ "${b#*.}" = "$b" ] && [ "$(head -c2 "$f" 2>/dev/null)" = '#!' ]; then printf '%s\n' "$f"
    fi
done > "$list"
BASE=$S_code_fork_base
if [ -n "$BASE" ] && [ "$in_git" -ne 1 ]; then
    fail "code.fork_base set but this is not a git work tree"
elif [ -n "$BASE" ] && ! git rev-parse --verify -q "$BASE^{commit}" >/dev/null; then
    fail "code.fork_base \"$BASE\" does not resolve to a commit"
elif [ -s "$list" ] && [ -n "$BASE" ]; then
    # Fork mode: only lines added since BASE, line numbers from the hunk headers.
    tr '\n' '\0' < "$list" | xargs -0 -r git diff -U0 --no-color --no-ext-diff "$BASE" -- \
        | LC_ALL=C awk '
            /^\+\+\+ b\// { f = substr($0, 7); next }
            /^@@/ { split($3, a, /[,+]/); ln = a[2]; next }
            /^\+/ { if ($0 ~ /[\200-\377]/) printf "%s:%d: non-ASCII (added since base)\n", f, ln; ln++ }' > "$out"
    if [ -s "$out" ]; then cat "$out" >&2; fail "non-ASCII in code added since $BASE (above)"; fi
elif [ -s "$list" ]; then
    tr '\n' '\0' < "$list" | xargs -0 -r env LC_ALL=C awk \
        '/[\200-\377]/ { printf "%s:%d: non-ASCII\n", FILENAME, FNR }' > "$out"
    if [ -s "$out" ]; then cat "$out" >&2; fail "non-ASCII in code (above); code is ASCII, docs may not be"; fi
fi
# code.unicode_files: strict like checks.skip; a listed file is noted, never silent.
for u in $CODEU; do
    grep -qxF -- "$u" "$umatched" \
        || fail "code.unicode_files names $u, which the code pass does not read (a doc, or in checks.skip)"
done
while IFS= read -r u; do
    n=$(LC_ALL=C awk '/[\200-\377]/ { n++ } END { print n + 0 }' "$u")
    printf 'check: note: %s: %s non-ASCII lines allowed by code.unicode_files (a D-nnn backs the entry)\n' "$u" "$n"
done < "$umatched"
rm -f "$umatched"

# 11. Never kill a process by name or pattern (rule 25). Check 9's file list, comments
# stripped (`//` in C-family and Rust, `#` elsewhere): `pkill`, `killall`, `kill` fed by
# `$(pgrep ...)`, `$(pidof ...)` or backticks, and `pgrep`/`pidof` piped into `xargs kill` fail
# with path:line. 2026-10-08: `pkill -u $(id -u) -x foot` closed every terminal of the owner
# and the Claude session with them (an adopter's handoff). The standard's own checker is exempt.
if [ -s "$list" ]; then
    grep -vx 'scripts/check-standard.sh' "$list" | tr '\n' '\0' | xargs -0 -r env LC_ALL=C awk '
        function bad() { printf "%s:%d: kill by process name or pattern\n", FILENAME, FNR }
        { line = $0 }
        FILENAME ~ /\.(rs|go|c|h|cc|cpp|hpp|cs|java|kt|zig|js|ts|gd)$/ { sub(/\/\/.*/, "", line) }
        FILENAME !~ /\.(rs|go|c|h|cc|cpp|hpp|cs|java|kt|zig|js|ts|gd)$/ { sub(/#.*/, "", line) }
        line ~ /(^|[^A-Za-z0-9_])(pkill|killall)([^A-Za-z0-9_]|$)/ { bad(); next }
        line ~ /kill[^|]*(\$\(|`) *(pgrep|pidof)/ { bad(); next }
        line ~ /(pgrep|pidof)[^|]*\|[^|]*xargs[^|]*kill/ { bad(); next }' > "$out"
    if [ -s "$out" ]; then
        cat "$out" >&2
        fail "kill by process name or pattern (above); rule 25: kill only a pid you recorded, or its process group"
    fi
fi
rm -f "$list" "$out"

# 10. An answered one-shot request is deleted in the ruling commit (README "<consumer>_request.md";
# owner 2026-10-07: "answered requests should be removed", 1,800 lines piled up in a week).
# `Kind: one-shot` in the header; answered = "Reciprocal notes" holds more than "(none yet)".
for f in ./*_request.md; do
    [ -f "$f" ] || continue
    grep -q '^Kind: *one-shot' "$f" || continue
    notes=$(awk '/^## Reciprocal notes/ { on = 1; next } /^## / { on = 0 } on && NF && !/^\(none yet\)/' "$f")
    [ -z "$notes" ] || fail "${f#./}: one-shot request answered (Reciprocal notes filled); delete it in the ruling commit"
done

# 12. Owner handovers are steps in chat, never pointers to documents (rule 4): notes, not
# failures. An H-n item that names RUN.md; a spikes/*/RUN.md with more than 5 lines inside
# code fences, a copy-paste list in the making (2.9.0, two device handoffs the same week).
# Only the queue's sections count: the template's own preamble says "never a pointer to
# RUN.md" and tripped the note in every adopter (2.10.0, an adopter's feedback).
if [ -f TODO_human.md ]; then
    n=$(awk '/^## / { on = 1 } on && /RUN\.md/ { n++ } END { print n + 0 }' TODO_human.md)
    [ "$n" -gt 0 ] && printf 'check: note: TODO_human.md names RUN.md on %s lines; an H-n carries its steps (rule 4)\n' "$n"
fi
# An H-n step that uses a shell variable no step of the same item sets: a new terminal has
# it empty (2.10.0, an adopter: an unset variable sent scp to the wrong account). Variables
# every shell has are skipped.
if [ -f TODO_human.md ]; then
    awk '
        BEGIN { n = split("HOME USER LOGNAME PWD OLDPWD PATH SHELL TERM LANG LC_ALL TMPDIR " \
                          "EDITOR VISUAL DISPLAY WAYLAND_DISPLAY XDG_RUNTIME_DIR XDG_CONFIG_HOME " \
                          "XDG_DATA_HOME XDG_CACHE_HOME XDG_STATE_HOME UID EUID HOSTNAME RANDOM " \
                          "SECONDS PPID", a, " ")
                for (i = 1; i <= n; i++) always[a[i]] = 1 }
        function flush(   v) {
            if (item != "")
                for (v in used)
                    if (!(v in set) && !(v in always))
                        printf "check: note: TODO_human.md %s uses $%s, which no step of it sets (rule 4)\n", item, v
            split("", used); split("", set) }
        /^## / { flush(); item = ""; on = 1; next }
        !on { next }
        /^- \*\*H-[0-9]+\*\*/ { flush(); match($0, /H-[0-9]+/); item = substr($0, RSTART, RLENGTH) }
        item == "" { next }
        { line = $0
          while (match(line, /[$][{]?[A-Za-z_][A-Za-z0-9_]*/)) {
              v = substr(line, RSTART, RLENGTH); sub(/^[$][{]?/, "", v); used[v] = 1
              line = substr(line, RSTART + RLENGTH) }
          line = $0
          while (match(line, /(^|[^A-Za-z0-9_$])[A-Za-z_][A-Za-z0-9_]*=/)) {
              v = substr(line, RSTART, RLENGTH); sub(/=$/, "", v); sub(/^[^A-Za-z_]/, "", v); set[v] = 1
              line = substr(line, RSTART + RLENGTH) }
          line = $0
          while (match(line, /(read( -r)?|for) [A-Za-z_][A-Za-z0-9_]*/)) {
              v = substr(line, RSTART, RLENGTH); sub(/^(read( -r)?|for) /, "", v); set[v] = 1
              line = substr(line, RSTART + RLENGTH) } }
        END { flush() }' TODO_human.md
fi
for f in spikes/*/RUN.md; do
    [ -f "$f" ] || continue
    n=$(awk '/^[ \t]*```/ { fence = !fence; next } fence && NF { n++ } END { print n + 0 }' "$f")
    [ "$n" -gt 5 ] && printf 'check: note: %s holds %s lines inside code fences; the session runs them (rule 4)\n' "$f" "$n"
done

# 13. No first-person authorship for the owner (rule 27): a note, never a failure, on the
# obvious forms in docs outside fenced blocks. The release precheck of the owner's public
# release standard does the hard version.
for f in $docs; do
    awk -v f="$f" '
        /^[ \t]*(```|~~~)/ { fence = !fence; next }
        fence { next }
        /(^|[^A-Za-z])I (wrote|built|coded|developed|made|implemented)([^A-Za-z]|$)/ {
            printf "check: note: %s:%d: first-person authorship (rule 27: the owner had it written)\n", f, FNR }' "$f"
done

# 14. A generated STATUS.md (a dashboard's) is never tracked: a note when git tracks it
# (2.10.0, the owner's dashboard: 97 repos tracked its file and stayed dirty).
if [ "$in_git" -eq 1 ] && git ls-files --error-unmatch STATUS.md >/dev/null 2>&1; then
    printf 'check: note: STATUS.md is tracked; it is generated: git rm --cached STATUS.md, add /STATUS.md to .gitignore\n'
fi

# 16. A TASKS row is one result, at most L (rule 30): a note when one T-nnn is the first id of more
# than 3 JOURNAL.md index rows; `<repo>:T-nnn` and longer ids are skipped, and so is a row TASKS.md
# marks done: the note is for a row still growing (2.16.0: an adopter's row sized L ran to 19
# entries; 2.16.1: every row it noted across the fleet was already done). Only the first id
# counts, the entry's work; later ones are citations (2.17.0: an adopter's research entries named
# a task they fed, and it was noted though nobody had worked on it).
if [ -f JOURNAL.md ]; then
    done_ids=$([ -f TASKS.md ] && awk -F'|' '$2 ~ /^ *T-[0-9]+ *$/ && $3 ~ /^ *done/ {
        gsub(/ /, "", $2); printf "%s ", $2 }' TASKS.md)
    awk -v done_ids=" $done_ids" '/^\| *[0-9][0-9][0-9][0-9] / {
            s = $0; off = 0
            while (match(s, /T-[0-9]+/)) {
                at = off + RSTART; c = at > 1 ? substr($0, at - 1, 1) : ""
                id = substr(s, RSTART, RLENGTH)
                if (c !~ /[A-Za-z0-9_:-]/) { n[id]++; break }
                off += RSTART + RLENGTH - 1; s = substr(s, RSTART + RLENGTH)
            } }
        END { for (id in n) if (n[id] > 3 && index(done_ids, " " id " ") == 0)
            printf "check: note: %s is the work of %d JOURNAL.md index rows; %s\n", id, n[id],
                "past its third entry a row is split (rule 30)" }' \
        JOURNAL.md | sort
fi

# 17. Prior art before the first spike (rule 31): a note when a spike's RUN.md or RESULTS.md is
# not yet in HEAD (the commit that adds it) while DESIGN section 1 has no `Searches:` line
# (2.16.0: an adopter ran five spikes before finding the closest tool its first search named).
if [ -f DESIGN.md ] && grep -q '^## 1\.' DESIGN.md \
        && ! awk '/^## 1\./ { on = 1; next } /^## / { on = 0 }
                  on && /^[-* ]*(\*\*)?Searches:/ { found = 1 } END { exit !found }' DESIGN.md; then
    for f in spikes/*/RUN.md spikes/*/RESULTS.md; do
        [ -f "$f" ] || continue
        [ "$in_git" -eq 1 ] && git cat-file -e "HEAD:$f" 2>/dev/null && continue
        printf 'check: note: %s is new and DESIGN section 1 has no Searches: line; %s\n' "$f" \
            'search for the closest tool and read it before the first spike (rule 31)'
        break
    done
fi

# 18. `waits on` in a TASKS status cell (rule 30; 2.17.0, research_task_kanban_organization's
# request): `waits on <id>[, <id>...]` names what must be done before the row can start; an id is
# read by WAIT_ONE above (`upstream <ref>` since 2.20.0: accepted, never ready), and a reason may
# follow the ids as ` (<reason>)` or `; <reason>` (2.18.0). `<repo>:handoff YYYY-MM-DD` (2.21.0) is
# never ready; a note once `../<repo>/<this repo>_handoff.md` is gone (applied: the receiver's report
# back names the row to wait on). Fails: a T-nnn that is no row here, a cycle, an
# H-n that TODO_human.md never held (a deleted H-n is done, rule 21; `**H-n**` items and `### H-n`
# headings both count, 2.18.0), a Q-n or O-n that DESIGN.md never held. A Q-n or O-n line marked
# RESOLVED or CLOSED, or deleted, is done. Notes: every target done (the row is ready), a sibling's
# TASKS.md or DESIGN.md missing, a cell no tool can read (a wait on an outside event stays prose).
if [ -f TASKS.md ] && grep -qE '^[|] *T-[0-9]+ *[|] *waits on' TASKS.md; then
    h_now=$(h_items)
    h_ever=$([ "$in_git" -eq 1 ] && git log -p --format= -- TODO_human.md 2>/dev/null \
        | grep -oE '[*][*]H-[0-9]+[*][*]|^[-+ ]#+ +H-[0-9]+' | grep -oE 'H-[0-9]+' | sort -u | tr '\n' ' ')
    q_ever=
    if grep -E '^[|] *T-[0-9]+ *[|] *waits on' TASKS.md | grep -qE '[QO]-[0-9]'; then
        q_ever=$([ "$in_git" -eq 1 ] && git log -p --format= -- DESIGN.md 2>/dev/null \
            | grep -oE '^[-+ ](- *|[|] *|#+ *)?([*][*])?[QO]-[0-9]+' | grep -oE '[QO]-[0-9]+' | sort -u | tr '\n' ' ')
    fi
    res=$(awk -F'|' -v one="$WAIT_ONE" -v h_now=" $h_now " -v h_ever=" $h_now $h_ever " \
        -v q_ever=" $q_ever " -v me="$(basename "$PWD")" '
        function sib(repo, id,    f, line, a, s, st, r) {
            f = "../" repo "/TASKS.md"; st = "norow"
            r = (getline line < f); if (r < 0) return "missing"
            while (r > 0) {
                split(line, a, "|"); s = a[2]; gsub(/ /, "", s)
                if (s == id) { st = a[3]; sub(/^ +/, "", st); break }
                r = (getline line < f)
            }
            close(f); return st
        }
        function qstat(f, id,    line, re, st, r) {  # a Q-n / O-n ledger line: open, done, norow, missing
            re = "^(- *|[|] *|#+ *)?([*][*])?" id "([*][*])?([^0-9]|$)"; st = "norow"
            r = (getline line < f); if (r < 0) return "missing"
            while (r > 0) {
                if (line ~ re) { st = (line ~ /RESOLVED|CLOSED/) ? "done" : "open"; break }
                r = (getline line < f)
            }
            close(f); return st
        }
        function reach(from, target, depth,    n, k, a) {
            if (depth > 500) return 0
            n = split(adj[from], a, " ")
            for (k = 1; k <= n; k++) {
                if (a[k] == target) return 1
                if (!(a[k] in seen)) { seen[a[k]] = 1; if (reach(a[k], target, depth + 1)) return 1 }
            }
            return 0
        }
        $2 ~ /^ *T-[0-9]+ *$/ {
            id = $2; gsub(/ /, "", id); st = $3; gsub(/^ +| +$/, "", st)
            row[id] = 1; status[id] = st; if (st ~ /^waits on/) wait[id] = st
        }
        END {
            ok = "^waits on " one "(, " one ")*( [(].*|; .*)?$"
            for (id in wait) {
                st = wait[id]
                if (st !~ ok) {
                    printf "N %s: \"%s\" names no T-nnn, H-n, Q-n, O-n, <repo>:handoff <date> or upstream <ref> %s\n", \
                        id, st, "a tool reads"
                    continue }
                ids = substr(st, 10); cut = index(ids, " ("); c2 = index(ids, "; ")
                if (c2 && (!cut || c2 < cut)) cut = c2
                if (cut) ids = substr(ids, 1, cut - 1)
                n = split(ids, t, ", "); open_ = 0; bad = 0
                for (i = 1; i <= n; i++) {
                    x = t[i]
                    if (x ~ /^upstream /) open_++
                    else if (x ~ /:handoff /) {
                        open_++; split(x, rp, ":"); f = "../" rp[1] "/" me "_handoff.md"
                        if (system("test -d \"../" rp[1] "\"")) printf "N %s waits on %s; ../%s is not here\n", id, x, rp[1]
                        else if ((getline line < f) < 0)
                            printf "N %s waits on %s; %s is gone (applied): wait on the row its report back names\n", id, x, f
                        close(f)
                    } else if (x ~ /^H-/) {
                        if (index(h_now, " " x " ")) open_++
                        else if (!index(h_ever, " " x " ")) {
                            printf "F %s waits on %s, which TODO_human.md never held\n", id, x; bad = 1 }
                    } else if (x ~ /^[QO]-/) {
                        s = qstat("DESIGN.md", x)
                        if (s == "open") open_++
                        else if (s != "done" && !index(q_ever, " " x " ")) {
                            printf "F %s waits on %s, which DESIGN.md never held\n", id, x; bad = 1 }
                    } else if (x ~ /:[QO]-/) {
                        split(x, rp, ":"); s = qstat("../" rp[1] "/DESIGN.md", rp[2])
                        if (s == "missing") printf "N %s waits on %s; ../%s/DESIGN.md is not here\n", id, x, rp[1]
                        else if (s == "norow") printf "N %s waits on %s, no line of ../%s/DESIGN.md\n", id, x, rp[1]
                        else if (s == "open") open_++
                    } else if (x ~ /:/) {
                        split(x, rp, ":"); s = sib(rp[1], rp[2])
                        if (s == "missing") printf "N %s waits on %s; ../%s/TASKS.md is not here\n", id, x, rp[1]
                        else if (s == "norow") printf "N %s waits on %s, no row of ../%s/TASKS.md\n", id, x, rp[1]
                        else if (s !~ /^done/) open_++
                    } else if (!(x in row)) { printf "F %s waits on %s, which is no row of TASKS.md\n", id, x; bad = 1 }
                    else { adj[id] = adj[id] " " x; if (status[x] !~ /^done/) open_++ }
                }
                if (!bad && open_ == 0) printf "N %s waits on what is all done: it is ready\n", id
            }
            for (id in wait) { split("", seen); if (reach(id, id, 0))
                printf "F %s is in a cycle of waits on; one of the rows cannot wait\n", id }
        }' TASKS.md | sort)
    while IFS= read -r line; do
        case $line in
            "F "*) fail "TASKS ${line#F } (rule 30)" ;;
            "N "*) printf 'check: note: TASKS %s (rule 30)\n' "${line#N }" ;;
        esac
    done <<EOF
$res
EOF
fi

# 19. A line the owner types stands alone (rule 4; 2.21.0, an adopter's request: a comma copied with
# the line reached the program twice). In TODO_human.md a backticked span right after "type", "run" or
# "paste" has nothing after its closing backtick on its line; a verb that ends a line governs a span
# that opens the next one. Key names and on-screen names inline pass: no such verb governs them.
# Fenced code blocks are skipped: a command in its own fenced block is the form rule 4 asks for (2.23.0,
# an adopter's request: no "Then `Enter`" line, a long command split with continuation lines).
if [ -f TODO_human.md ]; then
    res=$(awk '
        function tail_of(t) { sub(/^[ \t]+$/, "", t); if (t != "") print FNR "\t" substr(t, 1, 24) }
        /^[ \t]*```/ { fence = !fence; carry = 0; next }
        fence { next }
        {
            line = $0; low = tolower(line)
            if (carry && match(low, /^[ \t]*`[^`]+`/)) tail_of(substr(line, RSTART + RLENGTH))
            carry = 0; rest = low; off = 0
            while (match(rest, /(^|[^a-z0-9_])(type|run|paste)[ \t]+`[^`]+`/)) {
                t = substr(line, off + RSTART + RLENGTH); sub(/^[ \t]+$/, "", t)
                if (t != "") { print FNR "\t" substr(t, 1, 24); break }
                off += RSTART + RLENGTH - 1; rest = substr(low, off + 1)
            }
            if (low ~ /(^|[^a-z0-9_])(type|run|paste)[ \t]*$/) carry = 1
        }' TODO_human.md | sort -un -k1,1)
    while IFS='	' read -r ln t; do
        [ -n "$ln" ] || continue
        fail "TODO_human.md:$ln: the line to type goes on with \"$t\"; put it in its own fenced block" \
            "(a short value: alone on its own line), so no punctuation is copied with it (rule 4)"
    done <<EOF
$res
EOF
fi

# 20. Invisible characters in docs (rule 37; 2.21.0, an adopter's request): bidi controls (U+061C, U+200E,
# U+200F, U+202A..U+202E, U+2066..U+2069), zero-width characters (U+200B..U+200D, U+2060..U+2064), the
# byte-order mark U+FEFF and the Tags block (U+E0000..U+E007F) fail in every markdown file of the repo,
# tracked or new (handoffs and ignored files aside), fenced blocks included: they hide text from the
# owner's eye that a session still reads. Code already fails on any non-ASCII byte.
if [ "$in_git" -eq 1 ]; then git ls-files --cached --others --exclude-standard -- '*.md'
else find . -xdev -name '*.md' ! -path './.git/*' | sed 's|^\./||'; fi | sort -u | while IFS= read -r f; do
    [ -f "$f" ] || continue
    case "$f" in *_handoff.md) continue ;; esac
    # A fixture that holds them on purpose goes on checks.skip; the entry counts as used.
    if skipped "$f"; then skip_entry "$f" >> "$matched"; echo >> "$matched"; continue; fi
    LC_ALL=C awk -v f="$f" '
        /\330\234/ || /\342\200[\216\217]/ || /\342\200[\252-\256]/ || /\342\201[\246-\251]/ { k = "a bidi control" }
        /\342\200[\213-\215]/ || /\342\201[\240-\244]/ { k = (k ? k ", " : "") "a zero-width character" }
        /\357\273\277/ { k = (k ? k ", " : "") "a byte-order mark" }
        /\363\240[\200\201][\200-\277]/ { k = (k ? k ", " : "") "a tag character" }
        k { printf "check: %s:%d: %s\n", f, FNR, k; k = ""; bad = 1 }
        END { exit bad }' "$f" >&2 \
        || echo "invisible characters in $f (above): they hide text a session reads; delete them (rule 37)"
done > "$matched.inv"
while IFS= read -r line; do fail "$line"; done < "$matched.inv"
rm -f "$matched.inv"

# 21. Every W-n (a walkthrough, rule 38) cited in DESIGN.md, TASKS.md, TODO_human.md, POSTMORTEM.md or
# the journal has its `| W-n |` row in DESIGN.md's Walkthroughs table; `<repo>:W-n` and a W-n inside a
# longer id are skipped, as for B-n (2.21.0, an adopter's request).
wcited=""
for f in DESIGN.md TASKS.md TODO_human.md POSTMORTEM.md docs/journal/[0-9]*.md; do
    [ -f "$f" ] && wcited="$wcited $f"
done
# shellcheck disable=SC2086
wids=$([ -n "$wcited" ] && grep -ohE '(^|[^[:alnum:]_:-])W-[0-9]+' $wcited | grep -oE 'W-[0-9]+' | sort -u | not_ids)
for id in $wids; do
    grep -qE "^\| *$id *\|" DESIGN.md 2>/dev/null \
        || fail "$id cited but DESIGN.md's Walkthroughs table has no row for it (rule 38)"
done
# checks.not_ids validation: every entry is cited where check 5b or 21 reads, as they would read it.
for e in $NOTIDS; do
    # shellcheck disable=SC2086
    { [ -n "$bcited$wcited" ] && grep -qE "(^|[^[:alnum:]_:-])$e([^0-9]|\$)" $bcited $wcited; } \
        || fail "checks.not_ids names $e, which no file of checks 5b and 21 cites; drop it"
done

# 22. A command handed over deletes nothing at its destination (rule 39; 2.23.0, an adopter's request: a
# step's `rsync -a --delete` was retargeted by the owner and wiped the other directory). rsync with
# --delete, --delete-<anything>, --del, --remove-source-files or --remove-sent-files fails with path:line,
# in every file of the repo, tracked or new (git grep --untracked; ignored files aside). Code and other
# text: comments stripped ("//" in C-family files, "#" elsewhere, at a line start or after a blank),
# backslash-continued lines read as one. Markdown: a line in a fenced block, read the same way; in
# prose only a backticked span that names rsync, the flag and two operands (a source and a destination),
# so the rule's own `rsync --delete` passes. History is exempt: POSTMORTEM.md, CHANGELOG.md, JOURNAL.md,
# RESEARCH_*.md, docs/journal/, handoffs and requests, and this checker.
if [ "$in_git" -eq 1 ]; then git grep -lIF --untracked rsync 2>/dev/null
else grep -rlIF --exclude-dir=.git rsync . 2>/dev/null | sed 's|^\./||'; fi | while IFS= read -r f; do
    [ -f "$f" ] || continue
    case "$f" in scripts/check-standard.sh|*_handoff.md|*_request.md|docs/journal/*|*/docs/journal/*) continue ;; esac
    case "${f##*/}" in POSTMORTEM.md|CHANGELOG.md|JOURNAL.md|RESEARCH_*.md) continue ;; esac
    # A fixture that holds the flag on purpose goes on checks.skip; the entry counts as used.
    if skipped "$f"; then skip_entry "$f" >> "$matched"; echo >> "$matched"; continue; fi
    printf '%s\n' "$f"
done | tr '\n' '\0' | xargs -0 -r env LC_ALL=C awk '
    function flagged(s) {
        return s ~ /(^|[^A-Za-z0-9_.-])rsync([^A-Za-z0-9_.-]|$)/ \
            && s ~ /(^|[ \t"\047=,])--(delete[a-z-]*|del|remove-source-files|remove-sent-files)([^A-Za-z0-9_-]|$)/
    }
    function operands(s,   n, t, i, c) {
        sub(/.*rsync/, "", s); n = split(s, t, /[ \t]+/); c = 0
        for (i = 1; i <= n; i++) if (t[i] != "" && t[i] !~ /^-/) c++
        return c
    }
    function strip(s) {
        if (cfam) sub(/(^|[ \t])\/\/.*/, "", s); else sub(/(^|[ \t])#.*/, "", s)
        return s
    }
    function logical(s) {
        if (cont == "") start = FNR
        if (s ~ /\\$/) { cont = cont substr(s, 1, length(s) - 1) " "; return 0 }
        whole = cont s; cont = ""; return 1
    }
    FNR == 1 {
        fence = 0; cont = ""; md = FILENAME ~ /\.md$/
        cfam = FILENAME ~ /\.(rs|go|c|h|cc|cpp|hpp|cs|java|kt|zig|js|ts|gd)$/
    }
    md && /^[ \t]*(```|~~~)/ { fence = !fence; cont = ""; next }
    md && !fence {
        line = $0
        while (match(line, /`[^`]+`/)) {
            span = substr(line, RSTART + 1, RLENGTH - 2); line = substr(line, RSTART + RLENGTH)
            if (flagged(span) && operands(span) >= 2) { printf "%s\t%d\n", FILENAME, FNR; break }
        }
        next
    }
    { if (logical(strip($0)) && flagged(whole)) printf "%s\t%d\n", FILENAME, start }' > "$matched.rsync"
while IFS='	' read -r f ln; do
    [ -n "$f" ] || continue
    fail "$f:$ln: rsync with a deleting flag; copy without deleting, list stale files at the destination by name (rule 39)"
done < "$matched.rsync"
rm -f "$matched.rsync"

# checks.skip validation: every entry matched at least one doc or code file above.
for s in $SKIP; do
    n=$(grep -cxF -- "$s" "$matched")
    if [ "$n" -eq 0 ]; then fail "checks.skip names $s, which matches no file this check reads"
    else case "$s" in */) skip "$n code or doc files under $s (checks.skip)" ;; esac; fi
done
rm -f "$matched"

[ "$rc" -eq 0 ] && echo "check: ok"
exit "$rc"
