#!/usr/bin/env bash
# Read the regular runs' "<seconds> <suite>" lines from stdin. The
# executables passed as arguments are authoritative, including any
# benchmarks or skipped suites for which we have no timing.
set -euo pipefail
awk '
    BEGIN {
        n = ARGC
        for (i = 1; i < n; i++) { target[i] = ARGV[i]; delete ARGV[i] }
    }
    NF == 2 && $1 ~ /^[0-9]+$/ { elapsed[$2] += $1 }
    END {
        for (i = 1; i < n; i++) print elapsed[target[i]] + 0, target[i]
    }
' "$@" | LC_ALL=C sort -k1,1nr -k2,2 | cut -d" " -f2
