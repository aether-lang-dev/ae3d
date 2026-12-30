#!/usr/bin/env bash
# A throwaway, not for merging: on the Windows leg alone, the shaders written
# afresh of feat/graphics-round-1 and of this branch, then this branch's
# suites that a change to them touches, built, and run where they draw nothing.
# The patches and the logs go up as its artifact.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out/joined" "$out/round1"
out=$(cd "$out" && pwd)
root=$PWD
nproc
bin=$(sh scripts/glslang.sh) || { echo "no glslang"; exit 1; }
export PATH="$bin:$PATH"
"$bin/glslang.exe" --version | head -1
fresh() { # TREE OUT
    ( cd "$1" && git rev-parse HEAD > "$2/head.txt" && bash scripts/fresh_shaders.sh "$2" ) > "$2/fresh.txt" 2>&1
    echo "== fresh $2 exit $? after ${SECONDS} s"
    cat "$2/fresh.txt"
    for f in "$2"/*.log; do [ -f "$f" ] && { echo "-- $f"; tail -25 "$f"; }; done
}
other="$root/../round1"
(
    git clone -q --depth 1 --branch feat/graphics-round-1 --recurse-submodules --shallow-submodules https://github.com/aether-lang-dev/ae3d.git "$other" &&
        fresh "$other" "$out/round1"
) &
fresh "$root" "$out/joined"
build() { # NAME
    ./build.sh "tests/$1.ae" "$1" > "$out/build_$1.txt" 2>&1 && { echo "== $1 builds"; return 0; }
    echo "== $1 does not build"
    grep -nE "error|warning" -A8 "$out/build_$1.txt" | head -60
    return 1
}
for t in test_gpu test_gpu_lit_rq test_gpu_msl test_quoted_hashes test_glows test_gpu_signal test_gpu_lit; do
    build $t || continue
    timeout 900 ./build/$t > "$out/$t.txt" 2>&1
    echo "== $t exit $? $(grep -c '  FAIL' "$out/$t.txt") failed"
    grep -a "  FAIL" -A4 "$out/$t.txt" | cut -c1-300 | head -40
done
for t in test_lamps_in_gloss test_mirror_pictures test_passes_apart test_glossy_reflections test_rain_rings test_quality; do build $t; done
wait
echo "== all after ${SECONDS} s"
# The artifact is kept of a leg that fails alone.
exit 1
