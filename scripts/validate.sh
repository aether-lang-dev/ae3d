#!/usr/bin/env bash
# The Vulkan renderer under the Khronos validation layer, scene by scene.
#
#   scripts/validate.sh                  # every example
#   scripts/validate.sh zombie_city sand
#
# Each example is rebuilt first (an old binary would validate old code) and
# runs hidden for AE3D_VALIDATE_FRAMES frames (default 40) on Vulkan with the
# layer on. Prints each scene's diagnostic line count, the first few diagnostics of
# any that has errors, and exits non-zero if any scene had one. It needs the
# Vulkan SDK's layer: VK_LAYER_PATH pointing at it where the loader does not
# find it itself (on Windows, the SDK's Bin directory). AE3D_VALIDATE_SYNC=1
# adds the layer's synchronization validation, whose hazards count as
# errors (#410).
set -uo pipefail

frames="${AE3D_VALIDATE_FRAMES:-40}"
. scripts/validation_layer.sh
if [ "${AE3D_VALIDATE_SYNC:-0}" = 1 ]; then
    export $SYNC_VALIDATION
fi
scenes=("$@")
if [ "${#scenes[@]}" -eq 0 ]; then
    for f in examples/*.ae; do scenes+=("$(basename "$f" .ae)"); done
fi

failed=0
for scene in "${scenes[@]}"; do
    if ! ./build.sh "examples/$scene.ae" > /dev/null 2>&1; then
        printf '%-24s does not build\n' "$scene"
        failed=1
        continue
    fi
    bin="./build/$scene"
    [ -x "$bin" ] || bin="$bin.exe"
    out="$(VK_LOADER_DEBUG=layer VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation AE3D_API=vulkan AE3D_HIDDEN=1 \
           AE3D_FRAMES="$frames" timeout 180 "$bin" 2>&1)"
    status=$?
    if [ "$status" -ne 0 ]; then
        printf '%-24s exited %s\n' "$scene" "$status"
        tail -10 <<< "$out"
        failed=1
    elif ! grep -q '^ae3d: Vulkan on' <<< "$out"; then
        printf '%-24s did not start on Vulkan\n' "$scene"
        failed=1
    elif ! grep -Fq 'Insert instance layer "VK_LAYER_KHRONOS_validation"' <<< "$out"; then
        printf '%-24s validation layer missing\n' "$scene"
        failed=1
    fi
    diagnostics="$(validation_messages <<< "$out")"
    printf '%-24s %s\n' "$scene" "$(grep -c . <<< "$diagnostics")"
    if [ -n "$diagnostics" ]; then
        failed=1
        sed -n '1,10s/^/    /p' <<< "$diagnostics"
    fi
done
exit "$failed"
