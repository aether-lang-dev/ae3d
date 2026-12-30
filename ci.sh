#!/usr/bin/env bash
# A throwaway, not for merging: a figure's own rate (#2197), on the Windows leg alone.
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
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && { echo "== $2 built at $SECONDS s, warnings $(grep -c 'warning\[' "$out/build_$2.txt")"; return 0; }
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -60
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env "$@" timeout 900 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed; $(tail -n 1 "$out/$tag.txt" | cut -c1-200)"
}
suites() { # each built and run while there is time
    for t in "$@"; do
        [ $SECONDS -lt 2500 ] || { echo "== $t left out, no time"; continue; }
        build tests/$t.ae $t && run $t $t X=1
    done
}
suites test_own_rate test_rest_standing
if build benchmarks/bench_people_steps.ae steps; then
    for n in 1 2 3; do for own in 0 60 30; do run steps_own${own}_$n steps OWN=$own; done; done
    grep -ah "ms" "$out"/steps_own*.txt | head -60
fi
score() { grep -oE 'a toe skating [0-9.-]+ mm|fastest joint [0-9.]+ rad/s|a toe thrown [0-9.-]+ m/s|flickering [0-9.]+ rad at worst, [0-9]+ flickers|[0-9]+ goals reached|two capsules -?[0-9.]+ mm|touching in [0-9]+ steps|a sole [0-9.-]+ mm|a foot [0-9.-]+ mm' "$1" | tr '\n' ';'; }
if build tools/people_plaza.ae plaza; then
    for s in 1 2 3; do
        run w60_$s plaza AE3D_SEED=$s AE3D_FRAMES=3600 AE3D_EACH=1 AE3D_HZ=60 &
        run w120each_$s plaza AE3D_SEED=$s AE3D_FRAMES=3600 AE3D_EACH=1 AE3D_HZ=120 AE3D_OWN=0 &
        run w120own60_$s plaza AE3D_SEED=$s AE3D_FRAMES=3600 AE3D_EACH=1 AE3D_HZ=120 AE3D_OWN=60 &
        run w120own30_$s plaza AE3D_SEED=$s AE3D_FRAMES=3600 AE3D_EACH=1 AE3D_HZ=120 AE3D_OWN=30 &
        wait
    done
    for f in "$out"/w60_?.txt "$out"/w120each_?.txt "$out"/w120own60_?.txt "$out"/w120own30_?.txt; do echo "$(basename $f .txt): $(score $f)"; done
fi
rested() { # EXE TAG: rested against unrested, each person's hash at every step
    for s in 1 2 3; do
        run $2_rest_$s $1 AE3D_SEED=$s AE3D_FRAMES=1800 AE3D_HASH=1 &
        run $2_norest_$s $1 AE3D_SEED=$s AE3D_FRAMES=1800 AE3D_HASH=1 AE3D_NOREST=1 &
        wait
        grep -a "^hash" "$out/$2_rest_$s.txt" > a.txt; grep -a "^hash" "$out/$2_norest_$s.txt" > b.txt
        if cmp -s a.txt b.txt; then echo "$2 seed $s: $(wc -l < a.txt) steps, the same to the last bit"; else echo "$2 seed $s: parts at $(cmp a.txt b.txt)"; diff a.txt b.txt | head -2 | cut -c1-300; fi
    done
}
[ -e build/plaza.exe ] && rested plaza own
suites test_characters_avoid test_characters_meet test_walk_round_body test_walk_round_car test_frame_rates test_net_snapshot test_determinism test_feet_edges test_arrive test_joints_once test_slowing_turns test_character_walls
c=3959bf94b00abf507974db453eda307d7684118b
if [ $SECONDS -lt 2600 ]; then
    cp norest.patch "$out/"; git fetch -q --depth 1 origin $c && git checkout -q -f --detach $c && git submodule update --init --depth 1 deps/aephysics deps/ae2d
    git apply "$out/norest.patch" && build tools/people_plaza.ae plaza2206 && rested plaza2206 pr2206
fi
grep -aHE "FAIL|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -200
# The artifact is kept of a leg that fails alone.
exit 1
