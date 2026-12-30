#!/usr/bin/env bash
# A throwaway, not for merging: batch 5's switches over the suites linux-3 found,
# on the Windows leg alone; the outputs go up as its artifact.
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
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -40
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed"
}
for t in test_character_walls test_animlod test_humanoid; do
    build tests/$t.ae $t || continue
    run $t.new $t &
    run $t.old $t AE3D_RT_TRUNK=0 AE3D_RT_REACH=0 AE3D_RT_EASE=0 AE3D_K_DOWN=0 AE3D_K_SHORT=0 AE3D_K_CLIMB=0 &
    run $t.oldstand $t AE3D_RT_TRUNK=0 AE3D_RT_REACH=0 AE3D_RT_EASE=0 &
    wait
    run $t.nodown $t AE3D_K_DOWN=0 &
    run $t.noshort $t AE3D_K_SHORT=0 &
    run $t.noclimb $t AE3D_K_CLIMB=0 &
    wait
    run $t.noreach $t AE3D_RT_REACH=0 &
    run $t.notrunk $t AE3D_RT_TRUNK=0 &
    run $t.noease $t AE3D_RT_EASE=0 &
    wait
done
grep -aHE "kg, given|FAIL|checks passed|failure\(s\)|apart at tick" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
