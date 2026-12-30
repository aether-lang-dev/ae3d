#!/usr/bin/env bash
# A throwaway, not for merging: a leg fitted as straight as its lock, and 5 degrees
# short of it, over the suites that play fitted takes.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
for t in test_gait_size test_anim_pipeline test_jump test_stances test_humanoid test_animlod test_combat_takes test_feet_edges test_ik_constraints; do
    ./build.sh tests/$t.ae $t > "$out/build_$t.txt" 2>&1 || { echo "== $t does not build"; grep -nE "error|FAIL" -A6 "$out/build_$t.txt" | head -30; continue; }
    for k in 1.0 0.999; do
        ( AE3D_RT_MOST=$k timeout 900 ./build/$t > "$out/$t.$k.txt" 2>&1; echo "== $t most $k exit $? $(grep -c '  FAIL' "$out/$t.$k.txt") failed" ) &
    done
    wait
done
grep -aHE "FAIL|checks passed|failure\(s\)|checks failed|m/s|TRACE" "$out"/test_*.txt | grep -v "^T " | sed 's/.*parity-diag.//' | cut -c1-330 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
