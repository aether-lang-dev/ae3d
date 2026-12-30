#!/usr/bin/env bash
# A throwaway, not for merging: the plaza's 24 layouts and batch 5's switches,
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
for t in test_feet test_locomotion test_turn_spot test_velocity_cut test_go_to test_curve_stops test_feet_edges; do
    [ -f tests/$t.ae ] || continue
    build tests/$t.ae $t || continue
    run $t.new $t &
    run $t.path $t AE3D_HEAD=0 &
    run $t.old $t AE3D_PATH=0 AE3D_HEAD=0 &
    wait
done
if build tools/plaza_showcase.ae plaza; then
    for v in new path old; do
        case $v in new) P=1; H=1 ;; path) P=1; H=0 ;; old) P=0; H=0 ;; esac
        mkdir -p "$out/plaza_$v"
        l=1
        while [ $l -le 24 ]; do
            for n in 0 1 2 3; do
                run $((l + n)) plaza AE3D_PATH=$P AE3D_HEAD=$H AE3D_NOMARK=1 AE3D_PLAZA=1 AE3D_LABELS=0 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_FLICKS=1 AE3D_SEED=$((l + n)) AE3D_FRAMES=1200 &
            done
            wait
            l=$((l + 4))
        done
        for l in $(seq 1 24); do mv "$out/$l.txt" "$out/plaza_$v/$l.txt"; done
    done
fi
grep -aHE "FAIL|checks passed|failure\(s\)|walking on after|held .* degrees off" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -200
# The artifact is kept of a leg that fails alone.
exit 1
