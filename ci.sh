#!/usr/bin/env bash
# A throwaway, not for merging. feat/graphics-round-2 on two Linux legs with
# their software Vulkan, the shaders made first as the sources call for them:
#   linux-2: a fence's strands (#1467), bumps too small to see (#1449) and what
#            is drawn beside them, then the bumps' test over the lit shader as
#            it was, which has to fail
#   linux-3: the fog past its reach (#1320) and the impostors, then the fog's
#            test over the grid's history read as it was (#2213), which has to
#            fail
#   linux-5: the crowds in the depth prepass (#2193)
# The patch and the suites' outputs go up as each job's artifact.
branch=feat/graphics-round-2
old=
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    "Linux suites 1/6")
        suites="test_bumps_far test_strand_sheets test_cutout_far test_ground_layers test_tile_breakup test_topcoat test_surface_maps"
        old=test_bumps_far
        file=src/ae3d/shaders/lit/module.ae
        # The mean of the bumps never taken: the matte light as it was.
        was='s/if variance <= 0.0 || plane <= 0.0 { return one }/if variance <= 2.0 { return one }/' ;;
    "Linux suites 2/6")
        suites="test_fog_to_horizon test_volumetric_fog test_fog_sky test_fog_height test_impostor test_far_impostor test_impostor_copse"
        old=test_fog_to_horizon
        file=src/ae3d/shaders/module.ae
        was='s|vec3 coord = vec3(was, s / range.w);|vec3 coord = vec3(was, (s - 0.5) / range.w);|' ;;
    "Linux suites 4/6")
        suites="test_crowd_prepass test_posed_levels test_vk_prepass" ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
run() {  # SUITE NAME
    if ! ./build.sh "tests/$1.ae" "$1" >"$out/$2.build.txt" 2>&1; then
        echo "== $2 does not build"
        grep -aE "error" -A6 "$out/$2.build.txt" | head -30
        return
    fi
    rm -f "$out/$2.build.txt"
    began=$(date +%s)
    env AE3D_BACKENDS=vulkan timeout 600 "./build/$1" >"$out/$2.txt" 2>&1
    echo "== $2 exit $? in $(($(date +%s) - began)) s: $(grep -acE '^ *ok ' "$out/$2.txt") ok, $(grep -acE '^ *FAIL' "$out/$2.txt") failed"
    case $1 in
        test_strand_sheets | test_bumps_far | test_fog_to_horizon | test_crowd_prepass) cut -c1-400 "$out/$2.txt" | head -60 ;;
        *) grep -aE "FAIL|SKIP|checks|stale|VUID" "$out/$2.txt" | cut -c1-300 | head -30 ;;
    esac
}
shaders() {  # DIR
    mkdir -p "$1"
    date +%T
    ./scripts/fresh_shaders.sh "$1"
    echo "fresh_shaders exit $?"
    date +%T
    for f in "$1"/*.log; do [ -f "$f" ] && { echo "== $f"; tail -30 "$f"; }; done
    git diff --stat -- src tests examples | tail -40
}
work() {
    export AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_WIDTH=320 AE3D_HEIGHT=180
    out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
    mkdir -p "$out"
    out=$(cd "$out" && pwd)
    git fetch --depth 1 origin "$branch" && git checkout --force --detach FETCH_HEAD || return
    git rev-parse HEAD
    bin=$(./scripts/glslang.sh) || { echo "no glslang"; return; }
    PATH="$bin:$PATH"
    export PATH
    shaders "$out"
    for t in $suites; do run "$t" "$t"; done
    if [ -n "$old" ]; then
        git add -A src tests examples
        sed -i "$was" "$file"
        git diff -- "$file"
        shaders "$out/old"
        run "$old" "${old}_before"
    fi
    date +%T
}
# Read whole before it runs: the checkout above changes this file. The artifact
# is kept of a leg that fails alone.
{ work; exit 1; }
