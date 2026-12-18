#!/usr/bin/env bash
# A real ray-query device, an OpenGL context and a window are required.
# Fail closed on a missing backend, even for suites that normally allow skips.
set -euo pipefail
cd "$(dirname "$0")/.."
unset AE3D_RAY_REFLECTIONS AE3D_REFLECTION_ROUGHNESS AE3D_NO_RAYS AE3D_GI AE3D_RAYS AE3D_ALLOW_NO_BACKEND AE3D_PROBE_SIZE AE3D_GPU_TIMESTAMPS
export AE3D_BACKENDS=both
mkdir -p build/ray-gate

check_frame() {
    local suite=$1 mode=$2 log="build/ray-gate/$1-$2.log"
    echo "== $suite ($mode)"
    if ! "./build/$suite" >"$log" 2>&1 ||
       ! grep -q 'all checks passed' "$log" ||
       ! grep -qi 'Vulkan on ' "$log" ||
       grep -Eq 'SKIP|FAIL|no OpenGL context|VUID-|SYNC-HAZARD|Validation Error' "$log"; then
        cat "$log"
        return 1
    fi
    tail -1 "$log"
}

for suite in test_gi test_ray_shadows test_ray_occlusion test_ray_reflections test_morph test_environment test_sky_light test_particles_drawn test_scene_look test_pick test_pick_crowd test_quality test_backend_parity test_anisotropy test_tile_breakup test_reflection_probes test_vk_stages test_world_text test_overlay test_gpu_fxaa test_camera_path test_device_crowd test_cluster_cut test_vk_prepass test_vk_fence_wait test_screen_stage test_depth_precision test_fog_height test_clouds test_wind test_lit_hooks_drawn test_hdr test_ssr; do
    bash build.sh "tests/$suite.ae"
    check_frame "$suite" rays
    # The RT suites above explicitly reject a device without ray queries.
    case "$suite" in
        test_gi|test_ray_occlusion|test_ray_reflections) ;;
        test_ray_shadows) AE3D_GPU_TIMESTAMPS=0 check_frame "$suite" untimed ;;
        test_reflection_probes)
            AE3D_NO_RAYS=1 check_frame "$suite" raster
            for size in 64 256 512; do
                AE3D_PROBE_SIZE=$size check_frame "$suite" "size-$size"
            done
            ;;
        *) AE3D_NO_RAYS=1 check_frame "$suite" raster ;;
    esac
done
