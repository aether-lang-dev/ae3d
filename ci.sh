#!/usr/bin/env bash
# A throwaway, not for merging.
# The Windows leg: the shaders written afresh of
# feat/mirror-textures-on-round-1 (this tree), its suites that a change to
# them touches, built, and run where they draw nothing; and the branch on top
# of it (feat/material-mip-bias-2207) built with the same shaders.
# linux-2: test_plain_pixels on lavapipe before fix/beside-a-cut-2115 and with
# it, the shaders of that written afresh, and the suites that draw what it
# touches. The patches and the logs go up as each leg's artifact.
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    MINGW*" platform "*|MSYS*" platform "*|UCRT*" platform "*) leg=windows ;;
    Linux*" suites 1/6") leg=cut ;;
    Linux*" suites 2/6"|Linux*" suites 3/6") exec bash ci_next.sh ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
root=$PWD
nproc
bin=$(sh scripts/glslang.sh) || { echo "no glslang"; exit 1; }
export PATH="$bin:$PATH"
fresh() { # OUT
    git rev-parse HEAD > "$1/head.txt"
    bash scripts/fresh_shaders.sh "$1" > "$1/fresh.txt" 2>&1
    echo "== fresh exit $? after ${SECONDS} s"
    cat "$1/fresh.txt"
    for f in "$1"/*.log; do [ -f "$f" ] && { echo "-- $f"; tail -25 "$f"; }; done
}
build() { # OUT NAME
    ./build.sh "tests/$2.ae" "$2" > "$1/build_$2.txt" 2>&1 && { echo "== $2 builds"; grep -n "warning:" "$1/build_$2.txt" | head -5; return 0; }
    echo "== $2 does not build"
    grep -nE "error|warning" -A8 "$1/build_$2.txt" | head -60
    return 1
}
ran() { # OUT NAME
    build "$1" "$2" || return
    timeout 900 "./build/$2" > "$1/$2.txt" 2>&1
    echo "== $2 exit $? $(grep -c '  FAIL' "$1/$2.txt") failed $(grep -ac 'SKIP' "$1/$2.txt") skipped"
    grep -a "  FAIL" -A4 "$1/$2.txt" | cut -c1-300 | head -40
}
from() { # BRANCH DIR
    git clone -q --depth 3 --branch "$1" --recurse-submodules --shallow-submodules https://github.com/aether-lang-dev/ae3d.git "$2" && cd "$2"
}
if [ "$leg" = cut ]; then
    export AE3D_BACKENDS=vulkan
    mkdir -p "$out/before" "$out/with"
    from fix/beside-a-cut-2115 "$root/../cut" || exit 1
    head=$(git rev-parse HEAD)
    git checkout -q 60be1de21
    export AE3D_PROBE_PNG="$out/before"
    ran "$out/before" test_plain_pixels
    git checkout -q "$head"
    fresh "$out/with"
    export AE3D_PROBE_PNG="$out/with"
    ran "$out/with" test_plain_pixels
    unset AE3D_PROBE_PNG
    for t in test_gpu_layouts test_gpu_lit test_gpu_lit_rq test_gpu_msl test_gpu_pick test_quoted_hashes test_gpu_depth \
             test_fade_section test_cutout_far test_lit_hooks_drawn test_impostor test_far_impostor test_vk_prepass test_pick test_runtime_clip test_soft_fade test_glows; do
        [ -f "tests/$t.ae" ] && ran "$out/with" $t
    done
    echo "== all after ${SECONDS} s"
    exit 1
fi
"$bin/glslang.exe" --version | head -1
mkdir -p "$out/joined" "$out/bias"
fresh "$out/joined"
(
    from feat/material-mip-bias-2207 "$root/../bias" && git rev-parse HEAD > "$out/bias/head.txt" && git apply "$out/joined/shaders.patch"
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
