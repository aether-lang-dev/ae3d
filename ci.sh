#!/usr/bin/env bash
# A throwaway, not for merging: a turn's step as it sets off, the room for a
# figure's pairs, and poses made one step in so many, on the Windows leg alone.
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
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env "$@" timeout 900 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed"
}
for t in test_turn_spot test_crew_pool test_use test_go_to test_frame_rates; do
    build tests/$t.ae $t || continue
    run $t.new $t A=1 &
    run $t.old $t AE3D_STEP_OLD=1 &
    wait
done
for s in 0.02 0.07 1; do
    run test_crew_pool.$s test_crew_pool AE3D_LOCK_S=$s &
    run test_use.$s test_use AE3D_LOCK_S=$s &
    wait
done
if build tools/probe_paced.ae paced; then
    for hz in 60 120; do
        run paced.$hz.locked paced P_HZ=$hz AE3D_LOCK_S=1 &
        run paced.$hz.free paced P_HZ=$hz AE3D_LOCK_S=0 &
        wait
    done
fi
for t in test_beside_solids test_carried_box test_carried_load test_humanoid test_balance; do
    build tests/$t.ae $t && run $t.new $t A=1
done
run beside.mesh0 test_beside_solids AE3D_BESIDE_SCENE=0 AE3D_BS_MESH=1
run beside.mesh1 test_beside_solids AE3D_BESIDE_SCENE=1 AE3D_BS_MESH=1
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
