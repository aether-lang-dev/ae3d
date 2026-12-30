#!/usr/bin/env bash
# A throwaway, not for merging: the traces of #2054, #1817 and batch 5's two
# get-up suites, a part a Linux leg; the outputs go up as the leg's artifact.
case "$(uname -s) ${AE3D_CI_SHARD:-}" in
    "Linux 0/6"|"Linux 1/6"|"Linux 2/6"|"Linux 3/6"|"Linux 4/6") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"

build() { # FILE NAME
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && return 0
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -40
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env "$@" timeout 1500 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $?"
}

case "$AE3D_CI_SHARD" in
0/6)
    build tests/test_anim_pipeline.ae anim && run anim anim
    build tests/test_knockdowns.ae knock && run knock knock
    ;;
1/6)
    build tests/test_get_up_pair.ae pair && run pair pair AE3D_SU=0
    build tests/test_trip_kerb_character.ae trip && run trip trip
    build tests/test_get_up_arms_kerb.ae arms && run arms arms
    ;;
2/6)
    for t in feet_kerbs feet_edges feet_steep humanoid; do
        build "tests/test_$t.ae" "$t" || continue
        run "$t.0" "$t" AE3D_SU=0 AE3D_FT=0 &
        run "$t.1" "$t" AE3D_SU=0 AE3D_FT=1 &
        wait
    done
    if build tests/probe_k17.ae probe; then
        for sw in 0 1 2 3; do for sv in 120 80; do
            run "probe.$sw.$sv.0" probe AE3D_SU=0 AE3D_FT=0 SW=$sw SV=$sv SN=24 &
            run "probe.$sw.$sv.1" probe AE3D_SU=0 AE3D_FT=1 SW=$sw SV=$sv SN=24 &
            wait
        done; done
    fi
    ;;
3/6|4/6)
    build tools/plaza_showcase.ae plaza || exit 1
    first=1; last=24
    if [ "$AE3D_CI_SHARD" = 4/6 ]; then first=25; last=48; fi
    l=$first
    while [ $l -le $last ]; do
        for n in 0 1; do
            for ft in 0 1; do
                [ $((l + n)) -le $last ] && run "plaza.$((l + n)).$ft" plaza AE3D_NOMARK=1 AE3D_PLAZA=1 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_SEED=$((l + n)) AE3D_FRAMES=1200 AE3D_SU=0 AE3D_FT=$ft &
            done
        done
        wait
        l=$((l + 2))
    done
    ;;
esac
grep -ahE "^ci: |FAIL|checks passed|failure\(s\)|checks failed" "$out"/*.txt | cut -c1-600 | head -400
gzip -f "$out"/plaza.*.txt 2>/dev/null
# The artifact is kept of a leg that fails alone.
exit 1
