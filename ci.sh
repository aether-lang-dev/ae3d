#!/usr/bin/env bash
# A throwaway, not for merging: on the Windows leg alone.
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
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -60
    return 1
}
run() { # TAG NAME ARGS..
    tag=$1; exe=$2; shift 2
    timeout 1500 "./build/$exe" "$@" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $?"
    cat "$out/$tag.txt" | cut -c1-600 | head -400
}
build tools/measure_walk_turns.ae walk_turns && run walk_turns walk_turns detail
build tests/test_turn_takes.ae test_turn_takes && run test_turn_takes test_turn_takes
build tools/measure_turns.ae measure_turns && run measure_turns measure_turns
exit 1
