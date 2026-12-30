#!/usr/bin/env bash
# A throwaway, not for merging: steps laid along the way ahead (#1217), and with a walker's
# way turned as sharply as a person's: the suites that turn, and 12 plaza layouts each.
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
    env "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed"
}
if build tools/plaza_showcase.ae plaza; then
    for v in was ahead sharp blunt; do
        case $v in was) A=0; L=0; C=1 ;; ahead) A=1; L=0; C=1 ;; sharp) A=1; L=1.31; C=7.7 ;; blunt) A=0; L=1.31; C=1 ;; esac
        mkdir -p "$out/plaza_$v"
        for l in 1 5 9; do
            for n in 0 1 2 3; do
                run $((l + n)) plaza AE3D_K_AHEAD=$A AE3D_K_LAT=$L AE3D_K_CURVE=$C AE3D_PLAZA=1 AE3D_LABELS=0 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_FLICKS=1 AE3D_SEED=$((l + n)) AE3D_FRAMES=1200 &
            done
            wait
        done
        for l in $(seq 1 12); do mv "$out/$l.txt" "$out/plaza_$v/$l.txt"; done
    done
fi
for t in test_character_walls test_locomotion test_go_to test_turn_spot test_velocity_cut test_feet_edges; do
    build tests/$t.ae $t || continue
    run $t.was $t AE3D_K_AHEAD=0 &
    run $t.ahead $t &
    run $t.sharp $t AE3D_K_LAT=1.31 AE3D_K_CURVE=7.7 &
    run $t.blunt $t AE3D_K_AHEAD=0 AE3D_K_LAT=1.31 &
    wait
done
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -200
exit 1
