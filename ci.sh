#!/usr/bin/env bash
# A throwaway, not for merging: a swing kept to the side of an edge it goes to,
# off and on, over the suites that go up and down kerbs.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
for t in test_feet_kerbs test_feet_edges test_trip_kerb_character test_level_head test_head_carriage; do
    ./build.sh tests/$t.ae $t > "$out/build_$t.txt" 2>&1 || { echo "== $t does not build"; grep -nE "error|FAIL" -A6 "$out/build_$t.txt" | head -30; continue; }
    for k in 0 0.03; do
        ( AE3D_K_STICK=$k timeout 900 ./build/$t > "$out/$t.$k.txt" 2>&1; echo "== $t stick $k exit $? $(grep -c '  FAIL' "$out/$t.$k.txt") failed" ) &
    done
    wait
done
grep -aHE "FAIL|checks passed|failure\(s\)|checks failed|m/s|TRACE" "$out"/test_*.txt | grep -v "^T " | sed 's/.*parity-diag.//' | cut -c1-330 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
