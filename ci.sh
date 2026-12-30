#!/usr/bin/env bash
# A throwaway, not for merging: the traces of #2054, #1817 and batch 5's two
# get-up suites, on the Windows leg alone; the outputs go up as its artifact.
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
    env "$@" timeout 900 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed, at $SECONDS"
}
if build tests/test_get_up_pair.ae pair; then
    run pair pair AE3D_SU=0 &
    run pair.held pair AE3D_SU=0 AE3D_PL=1 &
    run pair.planned pair AE3D_SU=0 AE3D_PL=2 &
fi
build tests/test_trip_kerb_character.ae trip && run trip trip &
wait
old="AE3D_RT_TRUNK=0 AE3D_RT_REACH=0 AE3D_RT_EASE=0"
if build tests/test_fall_chain.ae chain; then
    { run chain chain AE3D_SU=0 AE3D_FL=1; run chain.notrunk chain AE3D_SU=0 AE3D_FL=1 AE3D_RT_TRUNK=0; } &
    { run chain.old chain AE3D_SU=0 AE3D_FL=1 $old; run chain.noreach chain AE3D_SU=0 AE3D_FL=1 AE3D_RT_REACH=0; run chain.noease chain AE3D_SU=0 AE3D_FL=1 AE3D_RT_EASE=0; } &
fi
if build tests/test_jump.ae jump; then { run jump jump AE3D_SU=0 AE3D_JUMP_TRACE=4; run jump.old jump AE3D_SU=0 AE3D_JUMP_TRACE=4 $old; } & fi
if build tests/test_walk_round_body.ae round; then { run round round AE3D_SU=0 AE3D_SEED=1 AE3D_SEEDS=2 AE3D_ROUND_STEPS=1 AE3D_ROUND_TRACE=1; run round.old round AE3D_SU=0 AE3D_SEED=1 AE3D_SEEDS=2 AE3D_ROUND_STEPS=1 AE3D_ROUND_TRACE=1 $old; } & fi
build tests/test_anim_pipeline.ae anim && { run anim anim & }
build tests/test_get_up_arms_kerb.ae arms && { run arms arms & }
build tests/test_knockdowns.ae knock && { { run knock knock; run knock.loaded knock AE3D_SU=0 AE3D_LOADED=1; } & }
for t in feet_kerbs feet_edges feet_steep humanoid; do
    build "tests/test_$t.ae" "$t" || continue
    { run "$t.0" "$t" AE3D_SU=0 AE3D_FT=0; run "$t.1" "$t" AE3D_SU=0 AE3D_FT=1; } &
done
if build tests/probe_k17.ae probe; then
    for sw in 0 1 2 3; do
        run "probe.$sw.120.0" probe AE3D_SU=0 AE3D_FT=0 SW=$sw SV=120 SN=24 &
        run "probe.$sw.120.1" probe AE3D_SU=0 AE3D_FT=1 SW=$sw SV=120 SN=24 &
        run "probe.$sw.80.0" probe AE3D_SU=0 AE3D_FT=0 SW=$sw SV=80 SN=24 &
        run "probe.$sw.80.1" probe AE3D_SU=0 AE3D_FT=1 SW=$sw SV=80 SN=24 &
        wait
    done
fi
wait
if build tools/plaza_showcase.ae plaza; then
    l=33
    while [ $l -le 80 ] && [ $SECONDS -lt 2850 ]; do
        i=$(((l - 1) % 48 + 1))
        for n in 0 1; do
            for ft in 0 1; do
                run "plaza.$((i + n)).$ft" plaza AE3D_NOMARK=1 AE3D_PLAZA=1 AE3D_LABELS=0 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_FLICKS=1 AE3D_SEED=$((i + n)) AE3D_FRAMES=1200 AE3D_SU=0 AE3D_FT=$ft &
            done
        done
        wait
        l=$((l + 2))
    done
fi
grep -ahE "^ci: |FAIL|checks passed|failure\(s\)|checks failed" "$out"/*.txt | cut -c1-600 | head -400
# The artifact is kept of a leg that fails alone.
exit 1
