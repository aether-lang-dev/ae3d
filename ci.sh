#!/usr/bin/env bash
# A throwaway, not for merging: a capsule along a mesh (#2211) and a wrist beside a wall
# (#2172), new and old by switch, on the Windows leg alone; the outputs are its artifact.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
build() { # FILE NAME
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && return 0
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -40
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    began=$(date +%s)
    env "$@" timeout 900 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed, $(( $(date +%s) - began )) s"
}
if build tests/test_beside_solids.ae beside; then
    # One at a time: it prints what the layer costs.
    run beside.new beside X=1
    run beside.oldends beside AE3D_MESH_ENDS=0 &
    run beside.oldwrist beside AE3D_BS_WRIST=0 &
    run beside.mesh.t beside AE3D_BESIDE_SCENE=3 AE3D_BESIDE_TRACE=1 &
    wait
fi
for t in test_carried_box test_carried_load test_tool_work test_hands_ring; do
    [ -f tests/$t.ae ] && build tests/$t.ae $t && { run $t $t X=1 & }
done
wait
grep -aHE "FAIL|checks passed|checks FAILED|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
