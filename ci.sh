#!/usr/bin/env bash
# A throwaway, not for merging: hands beside solids and on a ring, feet at
# kerbs, and poses made one step in so many, on the Windows leg alone.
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
if build tests/test_beside_solids.ae beside; then
    run beside.new beside A=1
    run beside.old beside AE3D_BS_ONSET=0 AE3D_BS_WRIST=0
    run beside.onset beside AE3D_BS_WRIST=0
    for s in 1 2; do
        run beside.new.t$s beside AE3D_BESIDE_SCENE=$s AE3D_BESIDE_TRACE=1 &
        run beside.old.t$s beside AE3D_BS_ONSET=0 AE3D_BS_WRIST=0 AE3D_BESIDE_SCENE=$s AE3D_BESIDE_TRACE=1 &
    done
    wait
    run beside.f07 beside AE3D_BS_FAST=0.7 &
    run beside.f14 beside AE3D_BS_FAST=1.4 &
    wait
fi
if build tests/test_hands_ring.ae ring; then run ring ring A=1; fi
if build tests/test_feet_kerbs.ae kerbs; then
    run kerbs.new kerbs A=1 &
    run kerbs.upold kerbs AE3D_UP_OLD=1 &
    run kerbs.soleold kerbs AE3D_SOLE_OLD=1 &
    wait
fi
if build tests/test_crew_pool.ae crew; then
    run crew.new crew AE3D_CREW_TRACE=1 &
    run crew.free crew AE3D_CREW_TRACE=1 AE3D_LOCK_S=0 &
    wait
    for s in 0.02 0.04 0.1; do run crew.$s crew AE3D_LOCK_S=$s; done
fi
if build tools/probe_paced.ae paced; then
    for hz in 60 120; do
        run paced.$hz.locked paced P_HZ=$hz AE3D_LOCK_S=1 &
        run paced.$hz.free paced P_HZ=$hz AE3D_LOCK_S=0 &
        wait
    done
fi
if build tools/plaza_showcase.ae plaza; then
    mkdir -p "$out/plaza"
    p="AE3D_NOMARK=1 AE3D_PLAZA=1 AE3D_LABELS=0 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_FLICKS=1 AE3D_FRAMES=1200"
    for l in 6 7 9 13 37; do
        run plaza/$l.new plaza $p AE3D_SEED=$l &
        run plaza/$l.soleold plaza $p AE3D_SEED=$l AE3D_SOLE_OLD=1 &
        run plaza/$l.upold plaza $p AE3D_SEED=$l AE3D_UP_OLD=1 &
        wait
    done
fi
for t in test_use test_feet_slab test_feet_edges test_go_to test_tool_work; do
    build tests/$t.ae $t || continue
    case $t in
        test_use) run $t.new $t A=1 & run $t.free $t AE3D_LOCK_S=0 & wait ;;
        test_feet_*) run $t.new $t A=1 & run $t.soleold $t AE3D_SOLE_OLD=1 & run $t.upold $t AE3D_UP_OLD=1 & wait ;;
        *) run $t.new $t A=1 ;;
    esac
done
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
