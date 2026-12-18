#!/usr/bin/env bash
# The Vulkan renderer under the Khronos validation layer, scene by scene.
#
#   scripts/validate.sh                  # every example
#   scripts/validate.sh zombie_city sand
#
# Each example is rebuilt first (an old binary would validate old code) and
# runs hidden for AE3D_VALIDATE_FRAMES frames (default 40) on Vulkan with the
# layer on. A failed build, compiler warning, failed launch, missing layer
# or validation diagnostic makes the run fail. It needs the
# Vulkan SDK's layer: VK_LAYER_PATH pointing at it where the loader does not
# find it itself (on Windows, the SDK's Bin directory). AE3D_VALIDATE_SYNC=1
# adds the layer's synchronization validation, whose hazards count as
# errors (#410).
set -uo pipefail

frames="${AE3D_VALIDATE_FRAMES:-40}"
. scripts/validation_layer.sh || exit 1
if [ "${AE3D_VALIDATE_SYNC:-0}" = 1 ]; then
    export $SYNC_VALIDATION
fi
scenes=("$@")
if [ "${#scenes[@]}" -eq 0 ]; then
    for f in examples/*.ae; do scenes+=("$(basename "$f" .ae)"); done
fi

log_dir="${AE3D_VALIDATE_LOG_DIR:-build/validation}"
mkdir -p "$log_dir" || exit 1
failed=0
for scene in "${scenes[@]}"; do
    if ! build_log="$(./build.sh "examples/$scene.ae" 2>&1)"; then
        printf '%-24s does not build\n' "$scene"
        tail -10 <<< "$build_log"
        failed=1
        continue
    fi
    if grep -Eiq 'warning:|warning\[|warning [A-Z]+[0-9]+:' <<< "$build_log"; then
        printf '%-24s build warnings\n' "$scene"
        printf '%s\n' "$build_log"
        failed=1
    fi
    bin="./build/$scene"
    [ -x "$bin" ] || bin="$bin.exe"
    out="$(VK_LOADER_DEBUG=layer VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation AE3D_API=vulkan AE3D_HIDDEN=1 \
           AE3D_FRAMES="$frames" timeout 180 "$bin" 2>&1)"
    status=$?
    printf '%s\n' "$out" > "$log_dir/$scene.log" || exit 1
    if [ "$status" -ne 0 ]; then
        printf '%-24s exited %s\n' "$scene" "$status"
        tail -10 <<< "$out"
        failed=1
        validation_messages <<< "$out"
        continue
    elif ! grep -q '^ae3d: Vulkan on' <<< "$out"; then
        printf '%-24s did not start on Vulkan\n' "$scene"
        tail -10 <<< "$out"
        failed=1
        continue
    elif ! grep -Fq 'Insert instance layer "VK_LAYER_KHRONOS_validation"' <<< "$out"; then
        printf '%-24s validation layer missing\n' "$scene"
        failed=1
        continue
    fi
    diagnostics="$(validation_messages <<< "$out")"
    printf '%-24s %s validation diagnostics\n' "$scene" "$(grep -c . <<< "$diagnostics")"
    if [ -n "$diagnostics" ]; then
        failed=1
        sed -n '1,10s/^/    /p' <<< "$diagnostics"
    fi
done
exit "$failed"
