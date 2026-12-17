#!/usr/bin/env bash
# Compare the sorted lists with multiplicity. A missing target or a target
# built twice must fail, even when both errors leave the count unchanged.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
tmp="$(mktemp -d)"
cleanup() {
    rm -f "$tmp/whole" "$tmp/parts" "$tmp/part" "$tmp/ci.sh" "$tmp/tests/test_early.ae" "$tmp/tests/test_late.ae"
    rmdir "$tmp/tests" "$tmp"
}
trap cleanup EXIT
mkdir "$tmp/tests"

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

# Inserting an earlier suite must leave an existing macOS cache warm.
cp ci.sh "$tmp/ci.sh"
touch "$tmp/tests/test_late.ae"
shard_of_late() {
    local k
    for ((k=0; k<5; k++)); do
        AE3D_CI_TIER=leaks AE3D_CI_GPU=0 AE3D_CI_SHARD="$k/5" bash "$tmp/ci.sh" --list-workload > "$tmp/part" || return 1
        if grep -Fxq tests/test_late.ae "$tmp/part"; then echo "$k"; return; fi
    done
    return 1
}
before="$(shard_of_late)"
touch "$tmp/tests/test_early.ae"
after="$(shard_of_late)"
test "$before" = "$after"

# A slow suite may have two backend runs. Include each requested target
# exactly once, including untimed benchmarks, and ignore unrelated timings.
ordered="$(printf '%s\n' '90 test_z' '5 test_a' '60 test_z' '1000 absent' '100 test_b' |
    bash scripts/order_leaks.sh test_a test_b bench_untimed test_z)"
test "$ordered" = "$(printf '%s\n' test_z test_b test_a bench_untimed)"
test "$(bash scripts/order_leaks.sh test_b test_a </dev/null)" = "$(printf '%s\n' test_a test_b)"
