#!/usr/bin/env bash
# A throwaway, not for merging: a scene's scripts started together, and before the change (#2075),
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
order() { # TAG
    for t in test_engine_order test_scene test_script test_components test_persist test_figure test_locomotion test_humanoid test_net_anim; do
        [ -f tests/$t.ae ] || continue
        build tests/$t.ae $t || continue
        run $t.$1 $t &
        [ "$1" = old ] && break
    done
    wait
}
order new
git fetch -q --depth 1 origin feat/batch-5-next && git checkout -q -f FETCH_HEAD -- src
order old
grep -aHE "FAIL|checks passed|failure\(s\)|failed|  ok   (every|one made|and none|each)" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
