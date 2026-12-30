#!/usr/bin/env bash
# A throwaway, not for merging: the traces of #1817, #1186, #1045 and the
# NinjaJump, on the Windows leg alone; the outputs go up as its artifact.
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
    s=$SECONDS
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && { echo "== built $2 in $((SECONDS - s)) s, at $SECONDS"; return 0; }
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -40
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env AE3D_SU=0 "$@" timeout 900 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed, at $SECONDS"
}
old="AE3D_RT_TRUNK=0 AE3D_RT_REACH=0 AE3D_RT_EASE=0"
if build tests/test_get_up_pair.ae pair; then
    for p in 0 1 2; do run pair.$p pair AE3D_PL=$p & done
    wait
fi
if build tests/test_feet_edges.ae edges; then
    for f in 0 1 2; do { run edges.$f edges AE3D_FT=$f; run w34.$f edges AE3D_FT=$f AE3D_EDGES_ONLY=34 AE3D_EDGES_TRACE=34; } & done
fi
if build tools/plaza_showcase.ae plaza; then
    wait
    for f in 0 1 2; do mkdir -p "$out/plaza_$f"; done
    { l=33
      while [ $l -le 44 ]; do
        for f in 0 1 2; do
            run "plaza_$f/$l" plaza AE3D_NOMARK=1 AE3D_PLAZA=1 AE3D_LABELS=0 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_FLICKS=1 AE3D_SEED=$l AE3D_FRAMES=1200 AE3D_FT=$f &
        done
        wait
        l=$((l + 1))
      done; } &
    plazas=$!
fi
if build tests/probe_fallways.ae ways; then
    { run ways.new ways; run ways.old ways $old; run ways.slow ways FW_PACE=0.6 FW_STEP=30; run ways.run ways FW_PACE=3.0 FW_STEP=30; } &
fi
if build tests/test_jump.ae jump; then
    { run jump jump AE3D_JUMP_ONLY=4 AE3D_JUMP_TRACE=4; run jump.old jump AE3D_JUMP_ONLY=4 AE3D_JUMP_TRACE=4 $old; run jump.nofeet jump AE3D_JUMP_ONLY=4 AE3D_JUMP_TRACE=4 AE3D_JUMP_NOFEET=1; } &
fi
if build tests/test_beside_solids.ae beside; then
    { for w in 0 1; do run beside.$w beside AE3D_LW=$w; run beside.t$w beside AE3D_LW=$w AE3D_BESIDE_TRACE=1 AE3D_BESIDE_SCENE=2; done; } &
fi
if build tests/test_feet_kerbs.ae kerbs; then { run kerbs.2 kerbs AE3D_FT=2; } & fi
if build tests/test_knockdowns.ae knock; then { run knock.loaded knock AE3D_LOADED=1; } & { run knock.su knock AE3D_SU=2; } & fi
wait
grep -ahE "^ci: |FAIL|checks passed|failure\(s\)|checks failed" "$out"/*.txt | cut -c1-600 | head -400
# The artifact is kept of a leg that fails alone.
exit 1
