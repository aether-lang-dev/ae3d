#!/usr/bin/env bash
# A throwaway, not for merging: a trunk over an edge met at both its ends, in
# ten slices, on the Windows leg alone.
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
    # One at a time: they print what the layer costs.
    run beside.new beside A=1
    run beside.old beside AE3D_BS_ENDS=0 AE3D_BS_SLICES=4
    run beside.ends beside AE3D_BS_SLICES=4
    run beside.slices beside AE3D_BS_ENDS=0
    for n in 5 6 7 8 9; do run beside.n$n beside AE3D_BS_SLICES=$n; done
    for s in 0 1 2; do
        run beside.new.t$s beside AE3D_BESIDE_SCENE=$s AE3D_BESIDE_TRACE=1 &
        run beside.old.t$s beside AE3D_BS_ENDS=0 AE3D_BS_SLICES=4 AE3D_BESIDE_SCENE=$s AE3D_BESIDE_TRACE=1 &
        run beside.ends.t$s beside AE3D_BS_SLICES=4 AE3D_BESIDE_SCENE=$s AE3D_BESIDE_TRACE=1 &
    done
    wait
fi
for t in test_overlap test_tool_work test_hands_ring; do
    build tests/$t.ae $t && run $t $t A=1
done
if build examples/docs/ik.ae docs_ik; then run docs_ik docs_ik A=1; fi
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
