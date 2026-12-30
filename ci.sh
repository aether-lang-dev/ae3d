#!/usr/bin/env bash
# A throwaway, not for merging: the six suites batch 5 turned red, at its head and by
# switch, on the Windows leg alone; the outputs go up as its artifact.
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
    began=$(date +%s)
    env "$@" timeout 900 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed, $(( $(date +%s) - began )) s"
}
old="AE3D_RT_TRUNK=0 AE3D_RT_REACH=0 AE3D_RT_EASE=0 AE3D_K_DOWN=0 AE3D_K_SHORT=0 AE3D_K_CLIMB=0"
if build tests/test_fall_chain.ae test_fall_chain; then
    run test_fall_chain.new test_fall_chain X=1 &
    run test_fall_chain.old test_fall_chain $old &
    run test_fall_chain.oldstand test_fall_chain AE3D_RT_TRUNK=0 AE3D_RT_REACH=0 AE3D_RT_EASE=0 &
    wait
    run test_fall_chain.notrunk test_fall_chain AE3D_RT_TRUNK=0 &
    run test_fall_chain.noreach test_fall_chain AE3D_RT_REACH=0 &
    run test_fall_chain.noease test_fall_chain AE3D_RT_EASE=0 &
    wait
    run test_fall_chain.nodown test_fall_chain AE3D_K_DOWN=0 &
fi
for t in test_beside_solids test_walk_round_body test_character_walls test_hands_ring test_crew_pool; do
    build tests/$t.ae $t && { run $t.new $t X=1 & }
    [ "$t" = test_walk_round_body ] && wait
done
wait
grep -aHE "FAIL|checks passed|checks FAILED|failure\(s\)|^ci: [0-9]" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
