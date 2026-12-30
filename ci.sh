#!/usr/bin/env bash
# A throwaway, not for merging. On two Linux legs with their software Vulkan:
#   linux-2: the crowd in the depth prepass (#2193) on feat/graphics-round-1
#   linux-3: the volumetric fog past its reach (#1320), its own branch
# The shaders are made first, as the sources call for them; the patch and the
# suites' outputs go up as each job's artifact.
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    "Linux suites 1/6")
        suites="test_crowd_prepass test_posed_levels test_gpu_crowd test_device_crowd test_cluster_cut test_vk_prepass
                test_far_impostor test_cluster_prepass"
        branch= ;;
    "Linux suites 2/6")
        suites="test_fog_to_horizon test_volumetric_fog test_fog_sky test_fog_height"
        branch=feat/fog-to-horizon-1320 ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
work() {
    export AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_WIDTH=320 AE3D_HEIGHT=180
    out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
    mkdir -p "$out"
    out=$(cd "$out" && pwd)
    if [ -n "$branch" ]; then
        git fetch --depth 1 origin "$branch" && git checkout --force --detach FETCH_HEAD || return
    fi
    git rev-parse HEAD
    bin=$(./scripts/glslang.sh) || { echo "no glslang"; return; }
    PATH="$bin:$PATH"
    export PATH
    date +%T
    ./scripts/fresh_shaders.sh "$out"
    echo "fresh_shaders exit $?"
    date +%T
    for f in "$out"/*.log; do [ -f "$f" ] && { echo "== $f"; tail -30 "$f"; }; done
    git diff --stat -- src tests examples | tail -40
    mkdir -p "$out/pictures"
    for t in $suites; do
        if ! ./build.sh "tests/$t.ae" "$t" >"$out/$t.build.txt" 2>&1; then
            echo "== $t does not build"
            grep -aE "error" -A6 "$out/$t.build.txt" | head -30
            continue
        fi
        rm -f "$out/$t.build.txt"
        pictures=()
        [ "$t" = test_crowd_prepass ] && pictures=("AE3D_PROBE_PNG=$out/pictures")
        began=$(date +%s)
        env AE3D_BACKENDS=vulkan "${pictures[@]}" timeout 600 "./build/$t" >"$out/$t.txt" 2>&1
        echo "== $t exit $? in $(($(date +%s) - began)) s: $(grep -acE '^ *ok ' "$out/$t.txt") ok, $(grep -acE '^ *FAIL' "$out/$t.txt") failed"
        if [ -n "$branch" ]; then cut -c1-400 "$out/$t.txt" | head -60
        else grep -aE "FAIL|SKIP|checks|stale|VUID" "$out/$t.txt" | cut -c1-300 | head -30; fi
    done
    date +%T
}
# Read whole before it runs: the checkout above changes this file. The artifact
# is kept of a leg that fails alone.
{ work; exit 1; }
