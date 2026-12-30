#!/usr/bin/env bash
# A throwaway, not for merging: people and a figure that lies (#996), new and old,
# on the Windows leg alone; the outputs are its artifact.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out/plaza"
out=$(cd "$out" && pwd)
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
plaza="AE3D_NOMARK=1 AE3D_PLAZA=1 AE3D_LABELS=0 AE3D_TICK=60 AE3D_CF=1 AE3D_EACH=1 AE3D_FLICKS=1 AE3D_FRAMES=1200"
if build tests/test_lying_people.ae lying; then run lying.new lying A=1 & else exit 1; fi
for t in test_prone_room test_carried_load test_get_up_pair test_walk_round_body test_characters_meet test_characters_avoid test_stances test_knockdowns; do
    build tests/$t.ae $t && { run $t.new $t A=1 & }
done
wait
build tools/plaza_showcase.ae plaza && for l in 4 6 13 28 37; do run plaza/$l.new plaza $plaza AE3D_SEED=$l & done
wait
if git fetch -q --depth 1 origin 74df7fadfe174a310920fd90b06e562efe889e3d && git checkout -q 74df7fadfe174a310920fd90b06e562efe889e3d -- src; then
    build tests/test_lying_people.ae lying_old && { run lying.old lying_old A=1 & }
    for t in test_get_up_pair test_walk_round_body test_characters_meet test_characters_avoid test_knockdowns; do
        build tests/$t.ae ${t}_old && { run $t.old ${t}_old A=1 & }
    done
    wait
    build tools/plaza_showcase.ae plaza_old && for l in 4 6 13 28 37; do run plaza/$l.old plaza_old $plaza AE3D_SEED=$l & done
    wait
fi
cat "$out"/lying.new.txt "$out"/lying.old.txt
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-400 | head -200
# The artifact is kept of a leg that fails alone.
exit 1
