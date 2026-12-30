#!/usr/bin/env bash
# A throwaway, not for merging: on the Windows leg alone, the shaders written
# afresh of feat/mirror-textures-on-round-1, its suites that a change to them
# touches, built, and run where they draw nothing; and the branch on top of it
# (feat/material-mip-bias-2207) built with the same shaders. The patches and
# the logs go up as its artifact.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out/joined" "$out/bias"
out=$(cd "$out" && pwd)
root=$PWD
nproc
bin=$(sh scripts/glslang.sh) || { echo "no glslang"; exit 1; }
export PATH="$bin:$PATH"
"$bin/glslang.exe" --version | head -1
git rev-parse HEAD > "$out/joined/head.txt"
bash scripts/fresh_shaders.sh "$out/joined" > "$out/joined/fresh.txt" 2>&1
echo "== fresh exit $? after ${SECONDS} s"
cat "$out/joined/fresh.txt"
for f in "$out"/joined/*.log; do [ -f "$f" ] && { echo "-- $f"; tail -25 "$f"; }; done
build() { # OUT NAME
    ./build.sh "tests/$2.ae" "$2" > "$1/build_$2.txt" 2>&1 && { echo "== $2 builds"; grep -n "warning:" "$1/build_$2.txt" | head -5; return 0; }
    echo "== $2 does not build"
    grep -nE "error|warning" -A8 "$1/build_$2.txt" | head -60
    return 1
}
ran() { # OUT NAME
    build "$1" "$2" || return
    timeout 900 "./build/$2" > "$1/$2.txt" 2>&1
    echo "== $2 exit $? $(grep -c '  FAIL' "$1/$2.txt") failed"
    grep -a "  FAIL" -A4 "$1/$2.txt" | cut -c1-300 | head -40
}
other="$root/../bias"
(
    git clone -q --depth 1 --branch feat/material-mip-bias-2207 --recurse-submodules --shallow-submodules https://github.com/aether-lang-dev/ae3d.git "$other" &&
        cd "$other" && git rev-parse HEAD > "$out/bias/head.txt" && git apply "$out/joined/shaders.patch"
    echo "== the shaders on the branch above: exit $?"
    for t in test_mip_bias test_material_key test_scene test_quoted_hashes; do [ -f "tests/$t.ae" ] && ran "$out/bias" $t; done
) > "$out/bias/all.txt" 2>&1 &
for t in test_gpu_pick test_gpu test_gpu_lit_rq test_gpu_msl test_quoted_hashes test_glows test_gpu_signal test_gpu_lit; do ran "$out/joined" $t; done
for t in test_lamps_in_gloss test_mirror_pictures test_passes_apart test_glossy_reflections test_rain_rings test_quality; do build "$out/joined" $t; done
wait
cat "$out/bias/all.txt"
echo "== all after ${SECONDS} s"
# The artifact is kept of a leg that fails alone.
exit 1
