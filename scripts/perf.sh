#!/usr/bin/env bash
# What each scene costs on the device, stage by stage, on Vulkan.
#
#   scripts/perf.sh                 # every scene, into docs/performance.md's table form
#   scripts/perf.sh sand zombie_city
#
# Each scene runs hidden for AE3D_PERF_FRAMES frames (default 240) three
# times, and the run with the highest frame rate is kept: on a machine
# where anything else is using the GPU, the other runs measured that too.
# The engine says the numbers itself (AE3D_PERF=1), so they are the device's
# own timestamps and the same on every machine; a number here that moves is
# the engine moving, not the tool.
set -euo pipefail

frames="${AE3D_PERF_FRAMES:-240}"
runs="${AE3D_PERF_RUNS:-3}"
warmup="${AE3D_PERF_FROM:-10}"
if ! [[ "$frames" =~ ^[1-9][0-9]*$ && "$runs" =~ ^[1-9][0-9]*$ && "$warmup" =~ ^(0|[1-9][0-9]*)$ ]] ||
   [ "$frames" -le "$warmup" ]; then
    echo "perf: use positive frame and run counts and a shorter non-negative warm-up" >&2
    exit 2
fi
measured=$((frames - warmup))
scenes=("$@")
[ "${#scenes[@]}" -gt 0 ] || scenes=(spinning_cube models lights caustics sand smooth_terrain voxel_world zombie_city zombie_street)

printf '| scene | fps | gpu ms | sky | opaque | occlusion | transparent | shadow | post | cpu ms | update ms | draws |\n'
printf '|---|---|---|---|---|---|---|---|---|---|---|---|\n'
for scene in "${scenes[@]}"; do
    bin="./build/$scene"
    [ -x "$bin" ] || bin="$bin.exe"
    if [ ! -x "$bin" ]; then
        printf '| %s | not built | | | | | | | | | | |\n' "$scene"
        continue
    fi
    best=""
    best_fps=0
    for run in $(seq 1 "$runs"); do
        # Shutdown can fail after printing a perfectly plausible fps.
        # Also reject a fallback backend or a window closed before the end.
        if ! log="$(AE3D_API=vulkan AE3D_PERF=1 AE3D_PERF_FROM="$warmup" AE3D_HIDDEN=1 AE3D_FRAMES="$frames" "$bin" 2>&1)"; then
            printf 'perf: %s run %s failed\n%s\n' "$scene" "$run" "$log" >&2
            exit 1
        fi
        out="$(printf '%s\n' "$log" | grep '^perf ' || true)"
        fps="$(printf '%s\n' "$out" | awk -v count="$measured" '
            /^perf backend=/ { reports++ }
            $2 == "backend=vulkan" && $3 == ("frames=" count) && $4 ~ /^fps=[0-9]+([.][0-9]+)?([eE][+-]?[0-9]+)?$/ {
                fps = substr($4, 5)
            }
            END { if (reports == 1 && fps + 0 > 0) print fps }')"
        if [ -z "$fps" ]; then
            printf 'perf: %s run %s expected %s measured Vulkan frames\n%s\n' "$scene" "$run" "$measured" "$log" >&2
            exit 1
        fi
        if [ -z "$best" ] || [ "$(awk -v a="$fps" -v b="$best_fps" 'BEGIN { print (a > b) ? 1 : 0 }')" = 1 ]; then
            best="$out"
            best_fps="$fps"
        fi
    done
    # A stage that ran in no time prints as 4.4e-06: the exponent is part of
    # the number, and awk reads it, so it rounds to nothing.
    field() { printf '%s\n' "$best" | sed -n "s/.* $1=\([0-9.e+-]*\).*/\1/p" | head -1 | awk '{printf "%.2f", $1}'; }
    printf '| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n' \
        "$scene" "$(field fps | awk '{printf "%.0f", $1}')" "$(field gpu_scene_ms)" \
        "$(field sky)" "$(field opaque)" "$(field occlusion)" "$(field transparent)" \
        "$(field gpu_shadow_ms)" "$(field gpu_post_ms)" "$(field cpu_ms)" "$(field update_ms)" \
        "$(printf '%s\n' "$best" | sed -n 's/.* draws=\([0-9]*\).*/\1/p' | head -1)"
done
