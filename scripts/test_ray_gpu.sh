#!/usr/bin/env bash
# A real ray-query device, an OpenGL context and a window are required.
# Fail closed on a missing backend, even for suites that normally allow skips.
set -euo pipefail
cd "$(dirname "$0")/.."
# These tests select their own renderers. A launcher's API override can
# otherwise send GL readback calls to a Vulkan window.
unset AE3D_API AE3D_DLSS
unset AE3D_RAY_REFLECTIONS AE3D_REFLECTION_ROUGHNESS AE3D_NO_RAYS AE3D_GI AE3D_RAYS AE3D_ALLOW_NO_BACKEND AE3D_PROBE_SIZE AE3D_GPU_TIMESTAMPS
export AE3D_BACKENDS=both
mkdir -p build/ray-gate
. scripts/validation_layer.sh
if [ "${AE3D_VALIDATE_SYNC:-0}" = 1 ]; then
    export AE3D_VK_VALIDATION=1 VK_LOADER_DEBUG=layer
    export $SYNC_VALIDATION
fi

check_frame() {
    local suite=$1 mode=$2 log="build/ray-gate/$1-$2.log"
    echo "== $suite ($mode)"
    if ! "./build/$suite" >"$log" 2>&1 ||
       ! grep -q 'all checks passed' "$log" ||
       ! grep -qi 'Vulkan on ' "$log" ||
       grep -Eq 'SKIP|FAIL|no OpenGL context' "$log" ||
       [ -n "$(validation_messages < "$log")" ]; then
        cat "$log"
        return 1
    fi
    if [ "${AE3D_VALIDATE_SYNC:-0}" = 1 ] &&
       ! grep -Fq 'Insert instance layer "VK_LAYER_KHRONOS_validation"' "$log"; then
        echo "$suite ($mode): validation layer missing" >&2
        exit 1
    fi
    tail -1 "$log"
}

# Builds write distinct programs, but draws share GPU timing and fixtures.
# Opt in to bounded compilation ahead of a single ordered rendering stream.
jobs=${AE3D_GPU_BUILD_JOBS:-1}
case "$jobs" in
    [1-8]) ;;
    *) echo "AE3D_GPU_BUILD_JOBS must be between 1 and 8" >&2; exit 2 ;;
esac
# On a cold tree the first build writes shared native objects and the
# runtime. Finish those before launching parallel program builds. Keep
# AE3D_STREAMLINE_ROOT consistent across builds that share this tree.
if ((jobs > 1)); then
    bash build.sh --natives >build/ray-gate/natives-build.log 2>&1 || {
        cat build/ray-gate/natives-build.log
        exit 1
    }
    cat build/ray-gate/natives-build.log
    if build_has_warnings <build/ray-gate/natives-build.log; then exit 1; fi
fi
suites=(test_gi test_ray_shadows test_ray_occlusion test_ray_reflections test_morph test_environment test_sky_light test_particles_drawn test_scene_look test_pick test_pick_crowd test_quality test_backend_parity test_anisotropy test_tile_breakup test_reflection_probes test_vk_stages test_world_text test_overlay test_gpu_fxaa test_camera_path test_camera_roll test_device_crowd test_cluster_cut test_cluster_prepass test_vk_prepass test_contact_history test_vk_fence_wait test_screen_stage test_depth_precision test_fog_height test_volumetric_fog test_clouds test_wind test_lit_hooks_drawn test_colour_grade test_hdr test_ssr)
pids=()
next=0
drain_builds() {
    local idx
    for ((idx=current; idx<next; idx++)); do
        wait "${pids[idx]}" || true
    done
}
current=0
trap drain_builds EXIT
for suite in "${suites[@]}"; do
    while ((next < ${#suites[@]} && next - current < jobs)); do
        target=${suites[next]}
        bash build.sh "tests/$target.ae" >"build/ray-gate/$target-build.log" 2>&1 &
        pids[next]=$!
        next=$((next + 1))
    done
    if ! wait "${pids[current]}" || build_has_warnings <"build/ray-gate/$suite-build.log"; then
        cat "build/ray-gate/$suite-build.log"
        exit 1
    fi
    current=$((current + 1))
    cat "build/ray-gate/$suite-build.log"
    check_frame "$suite" rays
    # The RT suites above explicitly reject a device without ray queries.
    case "$suite" in
        test_gi|test_ray_occlusion|test_ray_reflections) ;;
        test_ray_shadows) AE3D_GPU_TIMESTAMPS=0 check_frame "$suite" untimed ;;
        test_contact_history) AE3D_MSAA=0 AE3D_NO_RAYS=1 check_frame "$suite" raster ;;
        test_reflection_probes)
            AE3D_NO_RAYS=1 check_frame "$suite" raster
            for size in 64 256 512 192; do
                AE3D_PROBE_SIZE=$size check_frame "$suite" "size-$size"
            done
            ;;
        *) AE3D_NO_RAYS=1 check_frame "$suite" raster ;;
    esac
done

# The sort leaves some slots untouched. Both those transfer writes and
# the compute shader's live instances must be visible to the TLAS build.
if [ "${AE3D_VALIDATE_SYNC:-0}" = 1 ]; then
    AE3D_GPU_CROWD=1 AE3D_EYE=1 AE3D_VALIDATE_LOG_DIR=build/ray-gate \
        AE3D_VALIDATE_FRAMES="${AE3D_VALIDATE_FRAMES:-12}" bash scripts/validate.sh zombie_city
    grep -Fq 'shadows by ray' build/ray-gate/zombie_city.log
    grep -Fq 'sorted on the device' build/ray-gate/zombie_city.log
fi
