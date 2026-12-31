#!/usr/bin/env bash
# The bounds checks left in ae3d, a line a module (#1607): checked as the
# program runs (kept), proven and so left out (elided), and with no bound at
# all (unchecked).
#
#   tools/bce_table.sh [directory]        default build/bce
#
# Runs `ae check --bce-lines` over every tests/*.ae with the `ae` on PATH, and
# writes in the directory:
#   modules.txt   the table, most kept first
#   lines.txt     the same by source line, for finding where they are
#   *.ae.log      each test's own report, which says why a check is kept
# A line that several tests reach counts once, at the most any of them had: a
# generic or an inlined body can differ from one to the next. What no test
# imports is not counted.
#
# BCE_JOBS is how many run at once (the processors). Exits 1 if a test does
# not check: the table is short of whatever that test alone reaches.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-build/bce}"
jobs="${BCE_JOBS:-$(getconf _NPROCESSORS_ONLN)}"
mkdir -p "$out"
rm -f "$out"/*.ae.log "$out/failed.txt"
export out
printf '%s\n' tests/*.ae | xargs -P "$jobs" -I{} bash -c '
    ae check --bce-lines "$1" > "$out/$(basename "$1").log" 2>&1 || echo "$1" >> "$out/failed.txt"' _ {}
cat "$out"/*.ae.log | grep -E '^[^ ].*:[0-9]+ +kept=' | sort -u > "$out/lines.txt"
awk '
{
    for (i = 2; i <= 4; i++) { split($i, kv, "="); if (kv[2] + 0 > most[$1, kv[1]] + 0) most[$1, kv[1]] = kv[2] }
    seen[$1] = 1
}
function add(name, at) { K[name] += most[at, "kept"]; E[name] += most[at, "elided"]; U[name] += most[at, "unchecked"] }
END {
    for (at in seen) {
        m = at
        sub(/:[0-9]+$/, "", m); sub(/^.*\/share\/aether\//, "aether/", m); sub(/\/module\.ae$/, "", m); sub(/\.ae$/, "", m)
        add(m, at); add("TOTAL", at)
        if (m ~ /^src\//) add("TOTAL src/", at)
    }
    for (m in K) printf "%7d %7d %9d  %s\n", K[m], E[m], U[m], m
}' "$out/lines.txt" | sort -k1,1nr -k4 > "$out/modules.txt"
echo "   kept  elided unchecked   ($(ae version | head -1))"
head -30 "$out/modules.txt"
echo "the rest: $out/modules.txt"
if [ -s "$out/failed.txt" ]; then
    echo "bce_table: did not check:"; sed 's/^/  /' "$out/failed.txt"
    exit 1
fi
