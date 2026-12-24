#!/usr/bin/env bash
# live-decisions.sh prints the lines of an afkkit assumptions.md that no later line
# replaces: every `decision` line first, then every `mechanic` line, each group in file
# order.
#
# A line is `- D12 · decision · <choice> · alternative: <other> · why: <reason>`, and one
# that changes earlier lines ends in ` · replaces D7` or ` · replaces D7 D9`. A replaced
# line stays replaced when the line that replaced it is itself replaced.
#
# Exits 1 and prints only the bad lines, on stderr, when an entry has no ID or no kind,
# an ID repeats, or a `replaces` names an ID that no earlier line has. Lines that do not
# start with `- ` are ignored.
#
# Usage: live-decisions.sh <path to assumptions.md>
# Requires: awk. Bash 3.2 compatible.

set -u

[ $# -eq 1 ] || { echo "usage: live-decisions.sh <path to assumptions.md>" >&2; exit 2; }
[ -r "$1" ] || { echo "live-decisions.sh: cannot read $1" >&2; exit 2; }

awk '
  function bad(why) { printf "line %d: %s: %s\n", NR, why, $0 | "cat >&2"; failed = 1 }
  !/^- / { next }
  {
    id = $2
    if (id !~ /^D[0-9]+$/) { bad("no ID"); next }
    if ($4 != "decision" && $4 != "mechanic") { bad("no kind after the ID"); next }
    if (id in seen) { bad("repeated ID"); next }
    # The clause counts only at the end of the line, so a reason may use the word.
    if (match($0, / · replaces D[0-9]+([ ,]+D[0-9]+)*[ .]*$/)) {
      n = split(substr($0, RSTART), part, /[ ,.]+/)
      for (i = 1; i <= n; i++) {
        if (part[i] !~ /^D[0-9]+$/) continue
        if (!(part[i] in seen)) bad("replaces " part[i] ", which no earlier line has")
        dead[part[i]] = 1
      }
    } else if ($0 ~ /[Rr]eplaces D[0-9]+/) {
      bad("`replaces` must end the line, as ` · replaces D7`")
    }
    seen[id] = 1
    order[++count] = id
    kind[id] = $4
    text[id] = $0
  }
  END {
    if (failed) { close("cat >&2"); exit 1 }
    for (pass = 1; pass <= 2; pass++)
      for (i = 1; i <= count; i++) {
        id = order[i]
        if (!(id in dead) && kind[id] == (pass == 1 ? "decision" : "mechanic")) print text[id]
      }
  }
' "$1"
