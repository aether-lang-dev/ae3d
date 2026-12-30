#!/usr/bin/env bash
# A throwaway, not for merging: a run's own stop, on the Windows leg alone.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
nproc
build() { # FILE NAME
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && return 0
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -60
    return 1
}
run() { # TAG NAME
    timeout 900 "./build/$2" > "$out/$1.txt" 2>&1
    echo "== $1 exit $? $(grep -c '  FAIL' "$out/$1.txt") failed"
}
all="test_stop_speeds test_go_to test_locomotion test_velocity_cut test_feet_edges test_feet_kerbs test_use test_arrive test_stop_settle test_stop_commit test_turning_stops test_items test_humanoid test_frame_rates"
for t in $all; do build tests/$t.ae $t && { run $t.new $t & }; done
wait
base=560c9086cd0205fe71ad83e0285f901bb9cbdbb8
if git fetch -q --depth 1 origin $base && git checkout -q $base -- src; then
    for t in test_stop_speeds test_use test_go_to test_stop_settle test_arrive; do
        build tests/$t.ae ${t}_old && { run $t.old ${t}_old & }
    done
    wait; git checkout -q HEAD -- src
fi
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -200
for cm in 250 340 570; do
    for t in test_stop_speeds test_go_to test_use test_stop_settle test_locomotion; do
        AE3D_STOP_CM=$cm run $t.cm$cm $t &
    done
done; wait
cat "$out"/test_stop_speeds.new.txt "$out"/test_stop_speeds.old.txt
# The artifact is kept of a leg that fails alone.
exit 1
