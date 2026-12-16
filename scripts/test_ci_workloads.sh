#!/usr/bin/env bash
# Compare the sorted lists with multiplicity. A missing target or a target
# built twice must fail, even when both errors leave the count unchanged.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
tmp="$(mktemp -d)"
trap 'rm -f "$tmp/whole" "$tmp/parts" "$tmp/part"; rmdir "$tmp"' EXIT

check_split() {
    local tier=$1 n=$2 gpu=$3 scenes=$4 k
    export AE3D_CI_TIER="$tier" AE3D_CI_GPU="$gpu" AE3D_CI_SCENES="$scenes"
    AE3D_CI_SHARD=0/1 bash ci.sh --list-workload | sort > "$tmp/whole"
    test -s "$tmp/whole"
    : > "$tmp/parts"
    for ((k=0; k<n; k++)); do
        AE3D_CI_SHARD="$k/$n" bash ci.sh --list-workload > "$tmp/part"
        if [ "$k" = 0 ] && [ "$tier" != apps ]; then
            grep -Fxq tests/test_determinism.ae "$tmp/part"
            grep -Fxq tests/test_net_anim.ae "$tmp/part"
        fi
        echo "$tier $k/$n: $(wc -l < "$tmp/part") targets"
        cat "$tmp/part" >> "$tmp/parts"
    done
    sort "$tmp/parts" | diff -u "$tmp/whole" -
}

check_split suites 6 1 ""
check_split leaks 5 0 ""
check_split apps 2 1 ""
check_split apps 2 1 1
