#!/usr/bin/env bash
# Compare the sorted lists with multiplicity. A missing target or a target
# built twice must fail, even when both errors leave the count unchanged.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
tmp="$(mktemp -d)"
cleanup() {
    if [ -d "$tmp/sampling" ]; then
        rm -f "$tmp/sampling/build/test_scene"
        if [ -d "$tmp/sampling/build" ]; then rmdir "$tmp/sampling/build"; fi
        rmdir "$tmp/sampling"
    fi
    rm -f "$tmp/worker_a.out" "$tmp/worker_b.out" "$tmp/worker-joined" "$tmp/worker-release"
    rm -f "$tmp/absent.log" "$tmp/absent.status"
    if [ -d "$tmp/cost-report" ]; then
        rm -f "$tmp/cost-report/"{a.log,b.log,costs,summary}
        rmdir "$tmp/cost-report"
    fi
    rm -f "$tmp/report.sh" "$tmp/lib-result" "$tmp/lib-report/state" "$tmp/lib-report/build.log"
    if [ -d "$tmp/lib-report" ]; then rmdir "$tmp/lib-report"; fi
    rm -f "$tmp/VkLayer_khronos_validation.json"
    if [ -d "$tmp/stamp" ]; then
        rm -f "$tmp/stamp/native/platform/metal_surface.m" "$tmp/stamp/native/dlss/"{stub.c,streamline.h,streamline.cpp}
        rm -f "$tmp/stamp/"{ae,aetherc,builds,refuse,scripts/engine_library.sh}
        rm -f "$tmp/stamp/cache/libae3d/"{stamp,build.log,libae3d.so,libae3d.dylib}
        for dir in cache/libae3d cache; do
            if [ -d "$tmp/stamp/$dir" ]; then rmdir "$tmp/stamp/$dir"; fi
        done
        rmdir "$tmp/stamp/"{scripts,src,deps/aephysics,deps/ae2d,deps,native/platform,native/dlss,native} "$tmp/stamp"
    fi
    rm -f "$tmp/pinned" "$tmp/pinned_all" "$tmp/next" "$tmp/d.ae" "$tmp/e.ae" "$tmp/f.ae" "$tmp/whole" "$tmp/parts" "$tmp/part" "$tmp/ci.sh" "$tmp/tests/test_early.ae" "$tmp/tests/test_late.ae"
    rm -f "$tmp/tests/test_settle.ae" "$tmp/tests/test_walk_round_body.ae" "$tmp/test_settle.status" "$tmp/test_walk_round_body.status"
    rm -f "$tmp/tests/test_feet_edges.ae"
    rm -f "$tmp/tests/test_jump.ae" "$tmp/tests/test_crawl.ae" "$tmp/test_jump.status" "$tmp/test_crawl.status"
    rm -f "$tmp/first.status" "$tmp/ran" "$tmp/runs" "$tmp/pool-time" "$tmp/ready" "$tmp/tests/test_time.ae" "$tmp/tests/first.ae"
    rm -f "$tmp/tests/test_engine_voice.ae" "$tmp/tests/test_horde_scale.ae" "$tmp/tests/test_knockdowns.ae" "$tmp/tests/heavy.ae" "$tmp/library.log" "$tmp/a.ae" "$tmp/b.ae" "$tmp/c.ae"
    if [ -d "$tmp/stream/build" ]; then rmdir "$tmp/stream/build" "$tmp/stream"; fi
    rm -f "$tmp/test_stream.out"
    rm -f "$tmp/test_determinism.out" "$tmp/test_balance.out"
    for shader in test_gpu_sky test_gpu_ssao test_gpu_upscale; do
        rm -f "$tmp/$shader.out"
        if [ -d "$tmp/$shader" ]; then rmdir "$tmp/$shader"; fi
    done
    rm -f "$tmp/reused" "$tmp/balance-report" "$tmp/early-results" "$tmp/test_knockdowns.out"
    rm -f "$tmp/clean.out" "$tmp/finding.out" "$tmp/partial.out" "$tmp/absent.out"
    rm -f "$tmp/retry.out" "$tmp/retry.out.first" "$tmp/missing.out"
    rm -f "$tmp/.github/aether-version" "$tmp/.github/workflows/ci.yml"
    rmdir "$tmp/.github/workflows" "$tmp/.github" "$tmp/tests" "$tmp"
}
trap cleanup EXIT
# Success and skip keep the optional OpenGL label on the same result line.
(
    sed -n '/^report_result() {/,/^}/p; /^pass() {/p; /^skip() {/p' ci.sh > "$tmp/report.sh"
    . "$tmp/report.sh"
    skipped=0
    for reporting in 1 0; do
        suffix=''
        if [ "$reporting" = 1 ]; then suffix=' (OpenGL, not gating)'; fi
        pass 'value 25%' >"$tmp/lib-result"
        [ "$(<"$tmp/lib-result")" = "   ok    value 25%$suffix" ]
        skip example 'driver unavailable' >"$tmp/lib-result"
        [ "$(<"$tmp/lib-result")" = "   skip  example (driver unavailable)$suffix" ]
    done
    [ "$skipped" = 2 ]
)
# A callback can emit just a VUID. Also catch performance and SDK warnings.
(
    export VK_LAYER_PATH="$tmp"
    for version in 1.3.275 1.4.340 1.4.341 1.4.370; do
        printf '{"api_version": "%s"}\n' "$version" > "$tmp/VkLayer_khronos_validation.json"
        . scripts/validation_layer.sh
        case "$version" in
            1.3.275|1.4.340) [ "$SYNC_VALIDATION" = "$SYNC_OLD" ] ;;
            *) [ "$SYNC_VALIDATION" = "$SYNC_NEW" ] ;;
        esac
    done
    for message in 'warning[W0100]' 'file.c:2: warning: unused' 'file.c(2): warning C4100:'; do
        build_has_warnings <<< "$message"
    done
    if build_has_warnings <<< 'built: build/test_warnings (0 warnings)'; then exit 1; fi
    for message in 'carries a custom GLSL shader, which the Vulkan backend cannot compile at run time' \
        'Validation Error' 'Validation Warning' 'Validation Performance Warning' \
        '[streamline][warn]' '[streamline][error]' 'VUID-VkImageMemoryBarrier-oldLayout-01197' 'SYNC-HAZARD-WRITE-AFTER-WRITE'; do
        [ "$(validation_messages <<< "$message")" = "$message" ]
    done
    [ -z "$(validation_messages <<< 'Insert instance layer "VK_LAYER_KHRONOS_validation"')" ]
)
# A library consumer bypasses build.sh. Only the native sources used
# by ae build can invalidate this cache. The SDK adapter stays separate.
(
    mkdir -p "$tmp/stamp/"{src,deps/aephysics,deps/ae2d,native/platform,native/dlss}
    mkdir -p "$tmp/stamp/scripts"
    cp scripts/engine_library.sh "$tmp/stamp/scripts/"
    cd "$tmp/stamp"
    . scripts/engine_library.sh
    touch ae aetherc native/platform/metal_surface.m native/dlss/{stub.c,streamline.h}
    chmod +x ae aetherc
    export PATH="$PWD:$PATH"
    before="$(engine_library_stamp)"
    [ -n "$before" ]
    echo change > native/dlss/streamline.cpp
    [ "$before" = "$(engine_library_stamp)" ]
    for input in native/platform/metal_surface.m native/dlss/stub.c native/dlss/streamline.h; do
        echo change > "$input"
        after="$(engine_library_stamp)"
        [ "$before" != "$after" ]
        before="$after"
    done
    [ "$before" != "$(AETHER_LDFLAGS_EXTRA=-L/sample engine_library_stamp)" ]
    # The workflow's own steps: the same stamp on the command line, one
    # build for it, the stored package after that, and a new build once
    # an input changes. A build that fails stores nothing.
    [ "$before" = "$(bash scripts/engine_library.sh stamp)" ]
    cat > ae <<'EOF'
#!/bin/sh
[ -f refuse ] && { echo "error: refused"; exit 1; }
echo built >> builds
for out; do :; done
echo package > "$out"
EOF
    export AE3D_AETHERC_CACHE="$PWD/cache"
    bash scripts/engine_library.sh build | grep -q 'libae3d built'
    [ "$(cat cache/libae3d/stamp)" = "$(bash scripts/engine_library.sh stamp)" ]
    bash scripts/engine_library.sh build | grep -q 'libae3d cached'
    [ "$(wc -l < builds)" -eq 1 ]
    echo another > native/dlss/stub.c
    touch refuse
    if bash scripts/engine_library.sh build > /dev/null 2>&1; then exit 1; fi
    [ "$(cat cache/libae3d/stamp)" != "$(bash scripts/engine_library.sh stamp)" ]
    rm -f refuse
    bash scripts/engine_library.sh build | grep -q 'libae3d built'
    [ "$(wc -l < builds)" -eq 2 ]
    unset AE3D_AETHERC_CACHE
    rm -f native/dlss/streamline.h
    if engine_library_stamp >/dev/null 2>&1; then exit 1; fi
)
mkdir "$tmp/tests"
mkdir -p "$tmp/.github/workflows"

# Read releases from both sides of a frame comparison. A broken new pin
# must never quietly use the installed compiler or the previous value.
bash scripts/aether_version.sh >/dev/null
printf '  AETHER_REF: v0.990.0\r\n' >"$tmp/.github/workflows/ci.yml"
test "$(bash scripts/aether_version.sh "$tmp")" = v0.990.0
printf 'v0.993.0\r\n' >"$tmp/.github/aether-version"
test "$(bash scripts/aether_version.sh "$tmp")" = v0.993.0
printf 'v0.993.0\nOTHER=value\n' >"$tmp/.github/aether-version"
if bash scripts/aether_version.sh "$tmp" >/dev/null 2>&1; then exit 1; fi

check_split() {
    local tier=$1 n=$2 gpu=$3 scenes=$4 k suite
    export AE3D_CI_TIER="$tier" AE3D_CI_GPU="$gpu" AE3D_CI_SCENES="$scenes"
    AE3D_CI_SHARD=0/1 bash ci.sh --list-workload | sort > "$tmp/whole"
    test -s "$tmp/whole"
    # These suites have no checks before device or context creation.
    # Mixed suites still exercise CPU paths on workers without a GPU.
    if [ "$tier" = suites ] || [ "$tier" = leaks ]; then
        for suite in test_cpucanvas test_camera_roll test_morph test_instance_opacity; do
            grep -Fxq "tests/$suite.ae" "$tmp/whole"
        done
        if [ "$tier" = leaks ]; then
            if grep -Fxq tests/test_gl_toolkit_proc.ae "$tmp/whole"; then return 1; fi
        else
            grep -Fxq tests/test_gl_toolkit_proc.ae "$tmp/whole"
        fi
        for suite in test_weather test_gltf_crowd test_crowd_ecs test_hierarchy; do
            if grep -Eq '^// ci: opengl|API_GL|^import ae3d[.](gl|offscreen)$' "tests/$suite.ae"; then return 1; fi
            grep -Fq platform.API_VULKAN "tests/$suite.ae"
        done
        # test_agent_checkpoint reaches its first check from the window's
        # update callback. The Mac leak run spent 23 s on its no-window
        # exit (52683512570). Keep the separate OpenGL order test there.
        grep -Fxq "tests/test_engine_order.ae" "$tmp/whole"
        for suite in test_agent_checkpoint test_camera_path test_contact_history test_cpucanvas_drawn test_environment test_frame_limits test_lit_hooks_drawn test_mirror test_texture_stream test_world_text; do
            if [ "$AE3D_CI_GPU" = 0 ]; then
                if grep -Fxq "tests/$suite.ae" "$tmp/whole"; then return 1; fi
            else
                grep -Fxq "tests/$suite.ae" "$tmp/whole"
            fi
        done
    fi
    : > "$tmp/parts"
    for ((k=0; k<n; k++)); do
        AE3D_CI_SHARD="$k/$n" bash ci.sh --list-workload > "$tmp/part"
        if [ "$k" = 0 ] && [ "$tier" != apps ]; then
            grep -Fxq tests/test_determinism.ae "$tmp/part"
            grep -Fxq tests/test_net_anim.ae "$tmp/part"
        fi
        case "$tier:$k/$n" in
            leaks:0/4)
                grep -Fxq tests/test_gpu_ssao.ae "$tmp/part"
                grep -Fxq tests/test_stream.ae "$tmp/part"
                for name in test_walk_round_body test_get_up_pair test_gpu_upscale_time; do
                    grep -Fxq "tests/$name.ae" "$tmp/part"
                done
                for name in test_vehicle test_vehicle_ground test_vehicle_stand; do
                    grep -Fxq "tests/$name.ae" "$tmp/part"
                done
                if grep -Eq '/test_(horde_scale|engine_voice)[.]ae$' "$tmp/part"; then exit 1; fi ;;
            leaks:1/4)
                for name in test_gpu_sky test_crumple test_deaths test_knockdowns; do
                    grep -Fxq "tests/$name.ae" "$tmp/part"
                done ;;
            leaks:2/4)
                grep -Fxq tests/test_vehicle_damage.ae "$tmp/part"
                grep -Fxq tests/test_warp.ae "$tmp/part"
                grep -Fxq tests/test_balance.ae "$tmp/part"
                if grep -Fxq tests/test_stream.ae "$tmp/part"; then exit 1; fi ;;
            leaks:3/4)
                grep -Fxq tests/test_balance.ae "$tmp/part"
                grep -Fxq tests/test_knockdowns.ae "$tmp/part"
                # This worker keeps the gallery PNGs for the decoder.
                grep -Fxq tests/test_image_decode.ae "$tmp/part" ;;
            # The long suites by what they take, one after another to the leg
            # with the least to do. Two of the three longest on one leg would
            # be 12 minutes there.
            suites:0/6) grep -Fxq tests/test_backend_parity.ae "$tmp/part" ;;
            suites:1/6)
                grep -Fxq tests/test_gi.ae "$tmp/part"
                grep -Fxq tests/test_gpu_signal.ae "$tmp/part"
                grep -Fxq tests/test_posed_levels.ae "$tmp/part" ;;
            suites:2/6)
                grep -Fxq tests/test_far_impostor.ae "$tmp/part"
                grep -Fxq tests/test_glossy_reflections.ae "$tmp/part" ;;
            suites:3/6)
                grep -Fxq tests/test_hlod.ae "$tmp/part"
                grep -Fxq tests/test_lit_hooks_drawn.ae "$tmp/part" ;;
            suites:4/6)
                grep -Fxq tests/test_knockdowns.ae "$tmp/part"
                grep -Fxq tests/test_feet_edges.ae "$tmp/part"
                awk '$1 == "name:" { lane = $2 }
                     lane == "linux-5" && $1 == "shard:" && $2 == "4/6" { owner = 1 }
                     lane == "linux-5" && $1 == "packages:" && /valgrind/ { installed = 1 }
                     END { exit !(owner && installed) }' .github/workflows/ci.yml
                grep -Fxq tests/test_lamps_in_gloss.ae "$tmp/part" ;;
            suites:5/6)
                grep -Fxq tests/test_surface_flow.ae "$tmp/part"
                grep -Fxq tests/test_balance.ae "$tmp/part"
                grep -Fxq tests/test_cpucanvas_drawn.ae "$tmp/part" ;;
        esac
        echo "$tier $k/$n: $(wc -l < "$tmp/part") targets"
        cat "$tmp/part" >> "$tmp/parts"
    done
    # Balance and knockdowns each have two disjoint batches. Require both assignments
    # above and a single assignment for every other test.
    if [ "$tier:$n" = leaks:4 ]; then
        echo tests/test_knockdowns.ae >> "$tmp/whole"
        echo tests/test_balance.ae >> "$tmp/whole"
        sort -o "$tmp/whole" "$tmp/whole"
    fi
    sort "$tmp/parts" | diff -u "$tmp/whole" -
}

# The full camera collision flight uses a window. Keep the diagonal sweep
# covered on the headless Windows leg as well.
AE3D_CI_SHARD=0/1 AE3D_CI_TIER=platform AE3D_CI_GPU=0 bash ci.sh --list-workload > "$tmp/part"
grep -Fxq tests/test_camera_slide.ae "$tmp/part"
check_split suites 6 1 ""
# Every layer rerun must have an executable on that same worker.
: > "$tmp/parts"
for ((k=0; k<6; k++)); do
    export AE3D_CI_SHARD="$k/6"
    bash ci.sh --list-workload > "$tmp/part"
    for name in $(bash ci.sh --list-validation); do
        grep -Fxq "tests/$name.ae" "$tmp/part"
        echo "$name" >> "$tmp/parts"
    done
done
AE3D_CI_SHARD=0/1 bash ci.sh --list-validation | sort > "$tmp/whole"
sort "$tmp/parts" | diff -u "$tmp/whole" -
for name in test_motion_blur test_vk_host_target test_vk_native_window test_gi test_backend_parity; do
    grep -Fxq "$name" "$tmp/whole"
done
unset AE3D_CI_SHARD
check_split leaks 4 0 ""
# Verify the batch inherited by the executable, including an environment
# left over from a previous run. Listing both workers alone misses duplicates.
for slot in 0 1 2 3; do
    batch="$(AE3D_CI_TIER=leaks AE3D_CI_SHARD="$slot/4" AE3D_KNOCK_BATCH=invalid AE3D_BALANCE_BATCH=invalid bash -c '
        report_batch() { echo "${AE3D_KNOCK_BATCH-unset} ${AE3D_BALANCE_BATCH-unset}"; }
        trap report_batch EXIT
        source ./ci.sh --list-workload >/dev/null
    ')"
    case "$slot" in
        1) test "$batch" = "2 unset" ;;
        2) test "$batch" = "unset 2" ;;
        3) test "$batch" = "1 1" ;;
        *) test "$batch" = "unset unset" ;;
    esac
done
check_split apps 2 1 ""
check_split apps 2 1 1

# No suite with a second copy of contrib or a script may move
# onto libae3d. Check source and fallback optimisation independently.
awk -f scripts/suite_routes.awk tests/test_*.ae > "$tmp/whole"
grep -lE '^import[[:space:]]+(contrib|ae2d|vg)([.]|[[:space:]]|$)|^// ci: optimised|build/scripts|script_open' tests/test_*.ae > "$tmp/parts"
awk '$2 != "library" {print $1}' "$tmp/whole" | diff -u "$tmp/parts" -
grep -lE '^// ci: ((engine|consumer)-)?optimised' tests/test_*.ae > "$tmp/parts"
awk '$3 {print $1}' "$tmp/whole" | diff -u "$tmp/parts" -
printf '%s\n' tests/test_*.ae > "$tmp/parts"
awk '{print $1}' "$tmp/whole" | diff -u "$tmp/parts" -

# Status files must hold a single success value. Missing, empty and
# partially written failures must not be accepted by the suite runner.
(
    BUILD_DIR="$tmp"
    sed -n '/^status_ok() {/,/^}/p; /^built_ok() {/,/^}/p' ci.sh >"$tmp/report.sh"
    . "$tmp/report.sh"
    if built_ok first; then exit 1; fi
    for value in "" "1" "0 1" $'0\n1'; do
        printf '%s\n' "$value" >"$tmp/first.status"
        if built_ok first; then exit 1; fi
    done
    echo 0 >"$tmp/first.status"
    built_ok first
    rm -f "$tmp/first.status"
)

# A warning anywhere or an error at the start of any line fails the
# build, including a final line without a newline.
(
    sed -n '/^build_diagnostics() {/,/^}/p' ci.sh >"$tmp/report.sh"
    . "$tmp/report.sh"
    build_diagnostics "$tmp/absent.log"
    for value in "" "built: target" $'built: error_table\nno error' "  error"; do
        printf '%s' "$value" >"$tmp/absent.log"
        if build_diagnostics "$tmp/absent.log"; then exit 1; fi
    done
    for value in "warning" "file.c: warning: unused" $'building\nerror[E123]' $'ok\nwarning\npassed'; do
        printf '%s' "$value" >"$tmp/absent.log"
        build_diagnostics "$tmp/absent.log"
    done
    rm -f "$tmp/absent.log"
)

# Read each build log as a file, even when the preceding one lacks
# a final newline. Check source and library timings and the sorted list.
(
    BUILD_DIR="$tmp/cost-report"
    JOBS=4
    mkdir "$BUILD_DIR"
    sed -n '/^build_costs() {/,/^}/p' ci.sh >"$tmp/report.sh"
    . "$tmp/report.sh"
    build_costs 7 >"$BUILD_DIR/summary"
    test ! -s "$BUILD_DIR/summary"
    printf '%s' 'built: build/a (aetherc 2 s, cc 3 s, link 1 s)' >"$BUILD_DIR/a.log"
    printf '%s\n' 'built: build/b against libae3d (7 s)' >"$BUILD_DIR/b.log"
    build_costs 7 >"$BUILD_DIR/summary"
    grep -Fxq '        built 1 in 7 s, 4 at a time: aetherc 2 s (0 from its cache), cc 3 s, link 1 s in all' "$BUILD_DIR/summary"
    grep -Fxq '        and 1 against libae3d, 7 s in all' "$BUILD_DIR/summary"
    grep -Fxq '        slowest: b 7 s a 6 s' "$BUILD_DIR/summary"
)

# Successful source builds cannot hide a broken library on hosted CI.
(
    AE3D_CI_LIB_DIR="$tmp/lib-report"
    mkdir -p "$AE3D_CI_LIB_DIR"
    sed -n '/^engine_library_said() {/,/^}/p' ci.sh > "$tmp/report.sh"
    sed -n '/^build_one() {/,/^}/p' ci.sh >> "$tmp/report.sh"
    . "$tmp/report.sh"
    BUILD_DIR="$tmp"
    AE3D_CI_ROUTES=" absent.ae=library,0 "
    true &
    AE3D_CI_LIBRARY_PID=$!
    wait "$AE3D_CI_LIBRARY_PID"
    if build_one absent.ae; then exit 1; fi
    grep -q 'without publishing state' "$tmp/absent.log"
    grep -qx 1 "$tmp/absent.status"
    failures=0
    fail() { failures=$((failures + 1)); }
    report() {
        true &
        lib_pid=$!
        engine_library_said > "$tmp/lib-result" 2>&1
    }
    GITHUB_ACTIONS=true
    echo "built 7 3 cached" > "$AE3D_CI_LIB_DIR/state"
    report
    grep -q 'from the compile cache' "$tmp/lib-result"
    [ "$failures" = 0 ]
    echo "failed 414" > "$AE3D_CI_LIB_DIR/state"
    echo "fatal error: missing header" > "$AE3D_CI_LIB_DIR/build.log"
    report
    grep -q 'fatal error: missing header' "$tmp/lib-result"
    [ "$failures" = 1 ]
    : > "$AE3D_CI_LIB_DIR/state"
    report
    [ "$failures" = 2 ]
    AE3D_CI_LIB_DIR=""
    engine_library_said
    [ "$failures" = 2 ]
)

# Direct uses of omitted exports take the source route. A comment, string,
# similar symbol or method of a different receiver must not opt a suite out.
cat >"$tmp/library.log" <<'EOF'
warning: function 'core_instance_runs' has a parameter type that isn't representable in the --emit=lib ABI; skipping alias stub
warning: function 'clips_track_kinds' returns a tuple; --emit=lib alias stub skipped
warning: function 'clips_keys_kept' returns a tuple; --emit=lib alias stub skipped
warning: function 'physics_ragdoll_foot_planted' returns a tuple; --emit=lib alias stub skipped
warning: function 'physics_ragdoll_bone_velocity' returns a tuple; --emit=lib alias stub skipped
warning: function 'core_mesh_uv_at' returns a tuple; --emit=lib alias stub skipped
EOF
printf '%s\n' 'import ae3d.core' 'x = core.instance_runs(m)' >"$tmp/a.ae"
printf '%s\n' 'import ae3d.clips' 'x = foo(clips.keys_kept (m))' >"$tmp/b.ae"
printf '%s\n' 'import ae3d.clips' 'println("clips.keys_kept(a)") // clips.keys_kept(a)' \
    'clips.keys_kept_extra()' 'core.instance_runs(m)' >"$tmp/c.ae"
excluded="$(awk -f scripts/library_exclusions.awk "$tmp/library.log" "$tmp/a.ae" "$tmp/b.ae" "$tmp/c.ae")"
test "$excluded" = " $tmp/a.ae  $tmp/b.ae "
test -z "$(awk -f scripts/library_exclusions.awk "$tmp/library.log" tests/test_lookat.ae tests/test_gltf.ae)"
# The culling suite still exercises the array API. The benchmark reads
# runs directly and can link the shared engine.
excluded="$(awk -f scripts/library_exclusions.awk "$tmp/library.log" tests/test_instance_cull.ae benchmarks/bench_instance_cull.ae benchmarks/bench_animlod.ae)"
test "$excluded" = " tests/test_instance_cull.ae "
test -z "$(awk -f scripts/library_exclusions.awk "$tmp/library.log" tests/test_anim_memory.ae)"
# Optional trace paths also compile on every run. Calls to either
# tuple API would put the entire suite back on the source build.
test -z "$(awk -f scripts/library_exclusions.awk "$tmp/library.log" tests/test_settle.ae tests/test_deaths.ae)"
: >"$tmp/library.log"
test -z "$(awk -f scripts/library_exclusions.awk "$tmp/library.log" "$tmp/a.ae")"

# A CI benchmark still needs an optimised harness when it links the
# shared engine. Preserve the benchmark pool and all of its members.
awk -v compiler_ref=v0.993.0 -f scripts/suite_routes.awk benchmarks/bench_*.ae > "$tmp/pinned"
grep -Fxq "benchmarks/bench_animlod.ae library 2" "$tmp/pinned"
awk 'NF != 3 || $3 != 2 {exit 1}' "$tmp/pinned"

# The pinned compiler cannot use shader vector declarations or trailing
# quotes across the package boundary. Keep working imports on the library
# and try the library again automatically with the next compiler.
awk -v compiler_ref=v0.993.0 -f scripts/suite_routes.awk tests/test_*.ae > "$tmp/pinned"
for suite in test_cloud_shadows test_fog_height test_quoted_hashes test_wind test_gpu_depth; do
    grep -Fxq "tests/$suite.ae shader-source 0" "$tmp/pinned"
done
grep -Fxq "tests/test_cpucanvas.ae shader-source 0" "$tmp/pinned"
grep -Fxq "tests/test_cpucanvas_drawn.ae shader-source 0" "$tmp/pinned"
grep -Fxq "tests/test_gpu_ssao.ae shader-source 0" "$tmp/pinned"
grep -Fxq "tests/test_world_text.ae shader-source 1" "$tmp/pinned"
grep -Fxq "tests/test_vk_stages.ae shader-source 0" "$tmp/pinned"
grep -Fxq "tests/test_gpu_fxaa.ae library 0" "$tmp/pinned"
grep -Fxq "tests/test_gpu_ssao.ae library 0" "$tmp/whole"
# These tuples are unrepresentable in the pinned library. They must
# not wait for its build, even on a cold cache.
for suite in test_combat_takes test_rifle_ready test_stop_speeds; do
    grep -Fxq "tests/$suite.ae tuple-source 0" "$tmp/pinned"
done
printf '%s\n' 'import ae3d.ikrig' '    tip, _pad, heel = ikrig.feet_soles(r, f, w, 1)' > "$tmp/a.ae"
printf '%s\n' 'import ae3d.core' '    x, y = local_pair()' '    // a, b = core.pair()' '    a, b = local.pair()' > "$tmp/b.ae"
printf '%s\n' 'import ae3d.ikrig' '    a,b=ikrig.hands_palm(h,r,w,1)' > "$tmp/c.ae"
awk -v compiler_ref=v0.993.0 -f scripts/suite_routes.awk "$tmp/a.ae" "$tmp/b.ae" "$tmp/c.ae" > "$tmp/parts"
grep -Fxq "$tmp/a.ae tuple-source 0" "$tmp/parts"
grep -Fxq "$tmp/b.ae library 0" "$tmp/parts"
grep -Fxq "$tmp/c.ae tuple-source 0" "$tmp/parts"
# A quote of the suite's own that calls an engine @quotable function is
# whole against the library since Aether v0.1009.0 (#4138), so it builds
# there like any other: kept off it until then, the suites that quote one
# built from source on every runner.
awk -v compiler_ref=v0.1009.0 -f scripts/suite_routes.awk tests/test_*.ae > "$tmp/next"
for suite in test_screen_stage test_vk_stages test_pushers test_lit_hooks test_lit_hooks_drawn test_quoted_hashes test_gpu_fxaa test_gpu_depth test_fog_height; do
    grep -Fxq "tests/$suite.ae library 0" "$tmp/next"
done
sed -E 's/ (shader|tuple)-source / library /' "$tmp/pinned" > "$tmp/pinned_all"
sed -E 's/ (shader|tuple)-source / library /' "$tmp/whole" | diff -u - "$tmp/pinned_all"

# Selective imports of vec4[32] helpers, directly or through a fixture,
# failed with E0301 after building the library on v0.1039.0 (52812067133).
awk -v compiler_ref=v0.1039.0 -f scripts/suite_routes.awk tests/test_pushers.ae tests/test_pushers_lean.ae \
    tests/test_lit_hooks.ae examples/wheat_field.ae tests/test_gpu_lit.ae > "$tmp/parts"
for unit in tests/test_pushers tests/test_pushers_lean tests/test_lit_hooks examples/wheat_field; do
    grep -Fxq "$unit.ae shader-source 0" "$tmp/parts"
done
grep -Fxq "tests/test_gpu_lit.ae library 0" "$tmp/parts"

# These suites time the engine, so they can share its optimised build.
# Retain optimisation if the library is unavailable on a given runner.
for suite in crawl fall_heap writhe car_over_body springs; do
    grep -Fxq "tests/test_$suite.ae library 1" "$tmp/whole"
done
# These consumers must stay eligible for the shared engine package.
for suite in humanoid anim_pipeline morph characters_avoid persist persist_bodies net_rewind; do
    grep -Fxq "tests/test_$suite.ae library 0" "$tmp/whole"
done
# A suite importing aephysics.* builds against the library, which exports
# aephysics (#1682); contrib.* of its own still builds from source.
for suite in trip_kerb ragdoll_fit get_up physics_lifetime vehicle; do
    grep -Eq "^tests/test_$suite.ae library [012]$" "$tmp/whole"
done
# Direct consumers of the 2D submodule need its source, including examples.
awk -f scripts/suite_routes.awk examples/aevg_panel.ae examples/page_shapes.ae examples/scene2d_page.ae > "$tmp/parts"
for example in aevg_panel page_shapes scene2d_page; do
    grep -Fxq "examples/$example.ae dependency 0" "$tmp/parts"
done
for suite in vk_device_choice vk_host_target aevg pageshapes scene2d; do
    grep -Fxq "tests/test_$suite.ae dependency 0" "$tmp/whole"
done
# Simulation positions and standalone mesh hulls stay in the engine's world.
grep -Fxq "tests/test_agent_record.ae library 0" "$tmp/whole"
grep -Fxq "tests/test_physics.ae library 0" "$tmp/whole"
# Compression statistics are available as a value through libae3d.
grep -Fxq "tests/test_anim_memory.ae library 0" "$tmp/whole"
# These suites also time their own consumer code.
grep -Fxq "tests/test_items.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_breakoff.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_deaths.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_settle.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_physanim.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_crumple.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_car_strike.ae library 0" "$tmp/whole"
for suite in test_motion test_hit_reaction test_brace test_eat test_kneel test_motion_rest test_part_powered test_sit test_gltf test_lookat test_car_tear test_ragdoll_mass; do
    grep -Fxq "tests/$suite.ae library 0" "$tmp/whole"
done
grep -Fxq "tests/test_knockdowns.ae library 1" "$tmp/whole"
grep -Fxq "tests/test_collision_filter.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_handover.ae library 2" "$tmp/whole"
grep -Fxq "tests/test_ik_constraints.ae library 2" "$tmp/whole"
# The horde advances all phases in one engine call.
grep -Fxq "tests/test_horde_scale.ae library 2" "$tmp/whole"
awk -v host=Darwin -f scripts/suite_routes.awk tests/test_horde_scale.ae |
    grep -Fxq "tests/test_horde_scale.ae optimised 1"
grep -l '^// ci: consumer-optimised' tests/test_*.ae > "$tmp/parts"
awk '$3 == 2 {print $1}' "$tmp/whole" | diff -u "$tmp/parts" -

# Inserting an earlier suite must leave an existing macOS cache warm.
cp ci.sh "$tmp/ci.sh"
touch "$tmp/tests/test_late.ae"
shard_of_late() {
    local k
    for ((k=0; k<4; k++)); do
        AE3D_CI_TIER=leaks AE3D_CI_GPU=0 AE3D_CI_SHARD="$k/4" bash "$tmp/ci.sh" --list-workload > "$tmp/part" || return 1
        if grep -Fxq tests/test_late.ae "$tmp/part"; then echo "$k"; return; fi
    done
    return 1
}
before="$(shard_of_late)"
touch "$tmp/tests/test_early.ae"
after="$(shard_of_late)"
test "$before" = "$after"

# No longer in the fourth ordinary rotation slot. The memory check
# still belongs on the worker that installs Valgrind.
touch "$tmp/tests/test_feet_edges.ae"
AE3D_CI_TIER=suites AE3D_CI_GPU=1 AE3D_CI_SHARD=4/6 bash "$tmp/ci.sh" --list-workload > "$tmp/part"
grep -Fxq tests/test_feet_edges.ae "$tmp/part"

# Count every run, break ties as sort -rn does, and preserve the original
# order and duplicates for the leak scheduler.
(
    BUILD_DIR="$tmp"
    sed -n '/^if .*\$BUILD_DIR\/runs" \]; then/,/^fi$/p' ci.sh >"$tmp/report.sh"
    printf '%s\n' '2 test_b' '4 test_d' '4 test_a' '5 test_b' >"$tmp/runs"
    . "$tmp/report.sh" >"$tmp/ran"
    test "$(<"$tmp/ran")" = '        ran 4 in 15 s; slowest: test_b 5 s test_d 4 s test_a 4 s'
    test "$suite_times" = "$(<"$tmp/runs")"
    rm -f "$tmp/ran" "$tmp/runs"
)

# A slow suite may have two backend runs. Include each requested target
# exactly once, including untimed benchmarks, and ignore unrelated timings.
ordered="$(printf '%s\n' '90 test_z' '5 test_a' '60 test_z' '1000 absent' '100 test_b' |
    bash scripts/order_leaks.sh test_a test_b bench_untimed test_z)"
test "$ordered" = "$(printf '%s\n' test_z test_b test_a bench_untimed)"
test "$(bash scripts/order_leaks.sh test_b test_a </dev/null)" = "$(printf '%s\n' test_a test_b)"

# Only pending, explicitly optimised suites need estimated timings.
(
    . scripts/leak_workers.sh
    cd "$tmp"
    printf '%s\n' '// ci: engine-optimised' '// ci: optimised' > tests/test_early.ae
    printf '%s\n' '// ci: consumer-optimised' > tests/test_late.ae
    suite_times="4 test_done"
    seed_leak_times
    test "$suite_times" = '4 test_done'
    seed_leak_times test_late test_early
    test "$suite_times" = $'4 test_done\n60 test_late\n60 test_early'
    : > tests/test_early.ae
    : > tests/test_late.ae
    seed_leak_times test_early
    test "$suite_times" = $'4 test_done\n60 test_late\n60 test_early'
)

# The later build must run while an earlier one is unfinished. One build never
# publishes its status. A timing suite must wait for the pool to drain.
(
    TIER=leaks
    AE3D_CI_GPU=0
    JOBS=2
    BUILD_DIR="$tmp"
    echo '// ci: engine-optimised' >"$tmp/tests/heavy.ae"
    echo "    t0 = platform.time()" >"$tmp/tests/test_engine_voice.ae"
    touch "$tmp/tests/test_horde_scale.ae" "$tmp/tests/test_knockdowns.ae" "$tmp/tests/first.ae" "$tmp/tests/test_time.ae"
    echo '    t0 = platform.time()' >"$tmp/tests/test_early.ae"
    SUITES="$tmp/tests/test_engine_voice.ae $tmp/tests/test_time.ae $tmp/tests/test_early.ae $tmp/tests/test_late.ae $tmp/tests/first.ae"
    cp "$tmp/tests/heavy.ae" "$tmp/tests/test_jump.ae"
    cat "$tmp/tests/heavy.ae" "$tmp/tests/test_early.ae" >"$tmp/tests/test_crawl.ae"
    cp "$tmp/tests/heavy.ae" "$tmp/tests/test_settle.ae"
    cp "$tmp/tests/heavy.ae" "$tmp/tests/test_walk_round_body.ae"
    echo '    stamp = os.now_monotonic_ns()' >>"$tmp/tests/test_walk_round_body.ae"
    SUITES_BUILT="$SUITES $tmp/tests/test_settle.ae $tmp/tests/test_walk_round_body.ae $tmp/tests/test_jump.ae $tmp/tests/test_crawl.ae $tmp/tests/heavy.ae $tmp/tests/test_knockdowns.ae $tmp/tests/test_horde_scale.ae"
    prepare_builds() { :; }
    build_costs() { :; }
    engine_library_said() { :; }
    fail() { exit 1; }
    in_pool() {
        echo 0 >"$tmp/test_crawl.status"
        echo 0 >"$tmp/first.status"
        echo 0 >"$tmp/test_settle.status"
        echo 0 >"$tmp/test_walk_round_body.status"
        echo 0 >"$tmp/test_jump.status"
        for i in 1 2 3 4 5; do
            if grep -q test_jump "$tmp/ran" 2>/dev/null; then touch "$tmp/ready"; return; fi
            sleep 1
        done
        exit 1
    }
    run_built_suite() {
        case "$1" in
            */test_engine_voice.ae)
                test -s "$tmp/pool-time" && test -n "$isolated"
                test ! -e "$tmp/voice-ran"
                touch "$tmp/voice-ran"
                return ;;
            */test_horde_scale.ae)
                test -s "$tmp/pool-time" && test -n "$isolated"
                test -e "$tmp/voice-ran"
                rm "$tmp/voice-ran" ;;
            */test_knockdowns.ae) test -z "$isolated" ;;
            */test_time.ae|*/test_early.ae|*/test_crawl.ae|*/test_walk_round_body.ae|*/heavy.ae) test -s "$tmp/pool-time" ;;
            */test_settle.ae|*/test_jump.ae) test ! -e "$tmp/pool-time" ;;
            */test_late.ae) test -f "$tmp/ready" ;;
            *) test -s "$tmp/first.status" ;;
        esac
        echo "${1##*/}" >>"$tmp/ran"
    }
    . scripts/run_built_suites.sh
    test "$(cat "$tmp/ran")" = "$(printf '%s\n' first.ae test_settle.ae test_jump.ae test_late.ae test_horde_scale.ae test_knockdowns.ae test_time.ae test_early.ae test_walk_round_body.ae test_crawl.ae heavy.ae)"
)

# A single worker, a normal tier or a windowed run keeps the serial path.
# Join the isolated worker before reading even a failing heap report.
(
    . scripts/leak_workers.sh
    . scripts/read_leak_report.sh
    TIER=leaks
    leak_dir="$tmp"
    JOBS=1
    AE3D_CI_GPU=0
    start_early_leak test_knockdowns
    JOBS=3
    isolated=test_horde_scale start_early_leak test_knockdowns
    test -z "$early_leak_pid"
    AE3D_CI_GPU=1 start_early_leak test_knockdowns
    TIER=suites start_early_leak test_knockdowns
    leak_dir="" start_early_leak test_knockdowns
    start_early_leak test_other
    test -z "$early_leak_pid"
    in_pool() { echo "$JOBS $*" >>"$tmp/early-results"; }
    run_leak_pool test_a test_b
    leak_one() {
        # Keep the early worker alive until the pool records its capacity.
        local tries=100
        until grep -q '^3 leak_one test_knockdowns' "$tmp/early-results"; do
            tries=$((tries - 1))
            [ "$tries" -gt 0 ] || return 1
            sleep 0.05
        done
        echo "$1" >>"$tmp/$1.out"
        echo "1 leak for 80 total leaked bytes" >>"$tmp/$1.out"
        return 1
    }
    start_early_leak test_knockdowns
    test -n "$early_leak_pid"
    start_early_leak test_knockdowns
    start_early_leak test_balance
    test "$early_leak_name" = test_knockdowns
    run_leak_pool test_a test_knockdowns test_b
    # The same failed worker has now exited. Its report still counts.
    run_leak_pool test_a test_knockdowns test_b
    test "$JOBS" = 3
    test "$(cat "$tmp/early-results")" = "$(printf '%s\n' '3 leak_one test_a test_b' '3 leak_one test_knockdowns test_a test_b' '3 leak_one test_a test_b')"
    read_leak_report test_knockdowns
    test "$report" = "1 leak for 80 total leaked bytes"
    test "$(grep -c '^test_knockdowns$' "$tmp/test_knockdowns.out")" = 1
)

# A headless Mac runs a suite once, under leaks, and takes both verdicts
# from it. Only the suite's own line and a whole report make a pass, and
# clock readers, trails and OpenGL suites keep a run of their own.
(
    . scripts/leak_workers.sh
    TIER=leaks JOBS=3 AE3D_CI_GPU=0 CI_GL=report
    leak_dir="$tmp/once"
    BUILD_DIR="$tmp/once"
    mkdir -p "$leak_dir"
    sed -n '/^touches_gl() {/,/^}/p; /^suite_failure() {/,/^}/p' ci.sh > "$tmp/report.sh"
    . "$tmp/report.sh"
    pass() { echo "pass $1" >>"$tmp/once/said"; }
    suite_notes() { :; }
    run_suite() { echo "alone $1" >>"$tmp/once/said"; output=""; }
    in_pool() { shift; for t in "$@"; do leak_one "$t" || true; done; }
    leak_one() {
        echo "scan $1" >>"$tmp/once/said"
        case "$1" in
            test_good) printf '%s\n' "good: all checks passed" "Process 1: 0 leaks for 0 total leaked bytes." ;;
            test_lost) printf '%s\n' "lost: all checks passed" "Process 1: 2 leaks for 96 total leaked bytes." ;;
            test_wrong) printf '%s\n' "FAIL one" "Process 1: 0 leaks for 0 total leaked bytes." ;;
            test_died) printf '%s\n' "died: all checks passed" ;;
        esac >"$leak_dir/$1.out"
        return 1
    }
    for s in good lost wrong died clock gl; do : >"$tmp/once/test_$s.ae"; done
    echo '    t0 = platform.time()' >"$tmp/once/test_clock.ae"
    echo '    api = platform.API_GL' >"$tmp/once/test_gl.ae"
    one_run "$tmp/once/test_good.ae"
    # A reported failure cannot put the scheduler into its replay phase.
    suite_failure $'did not signal\nFAIL earlier' >/dev/null
    test -z "$quiet"
    quiet=1
    if one_run "$tmp/once/test_good.ae"; then exit 1; fi
    quiet=""
    if one_run "$tmp/once/test_clock.ae"; then exit 1; fi
    # The clock may occur only on a later line, including a final line
    # with no newline. A lookalike identifier must stay eligible.
    for token in 'monotonic(' 'os.time(' 'clock_ns(' 'tests.lib.pace'; do
        printf 'import other\n    %s' "$token" >"$tmp/once/test_clock_late.ae"
        if one_run "$tmp/once/test_clock_late.ae"; then exit 1; fi
    done
    printf 'platformXtime(0) testsYlibYpace' >"$tmp/once/test_similar.ae"
    one_run "$tmp/once/test_similar.ae"
    if one_run "$tmp/once/test_gl.ae"; then exit 1; fi
    for line in 'import ae3d.gl' 'import ae3d.offscreen (draw)' 'import ae3d.gl as gl'; do
        printf '%s\n%s' '// a header' "$line" >"$tmp/once/test_gl.ae"
        if one_run "$tmp/once/test_gl.ae"; then exit 1; fi
    done
    printf '%s\n' 'import ae3d.gltf' 'import ae3d.offscreen_extra' '// import ae3d.gl' >"$tmp/once/test_similar.ae"
    one_run "$tmp/once/test_similar.ae"
    if one_run tests/test_determinism.ae; then exit 1; fi
    if one_run tests/test_net_anim.ae; then exit 1; fi
    if one_run tests/test_stream.ae; then exit 1; fi
    if AE3D_CI_GPU=1 one_run "$tmp/once/test_good.ae"; then exit 1; fi
    if TIER=suites one_run "$tmp/once/test_good.ae"; then exit 1; fi
    if AE3D_CI_ONE_RUN=0 one_run "$tmp/once/test_good.ae"; then exit 1; fi
    # A suite held to a clock is put off until the scans are over, then run
    # by itself, once. No other suite is put off, nor any where each suite
    # is still run by itself.
    echo 'import tests.lib.pace' >"$tmp/once/test_pace.ae"
    run_built_suite() {
        if wait_for_quiet "$1"; then return; fi
        echo "ran ${1##*/}" >>"$tmp/once/quiet"
    }
    run_built_suite "$tmp/once/test_clock.ae"
    run_built_suite tests/test_motion_cost.ae
    run_built_suite "$tmp/once/test_good.ae"
    run_built_suite "$tmp/once/test_pace.ae"
    AE3D_CI_ONE_RUN=0 run_built_suite tests/test_horde_scale.ae
    echo scans >>"$tmp/once/quiet"
    run_clocked_suites
    run_clocked_suites
    test "$(cat "$tmp/once/quiet")" = "$(printf '%s\n' 'ran test_good.ae' 'ran test_horde_scale.ae' scans 'ran test_clock.ae' 'ran test_motion_cost.ae' 'ran test_pace.ae')"
    # While the builds run it is scanned and judged at once, and after them
    # by the pool. The pool never scans one twice.
    build_pid=1
    scan_once test_good
    echo 5 >"$BUILD_DIR/pool-time"
    scan_once test_lost
    scan_once test_wrong
    scan_once test_died
    run_leak_pool test_died test_good test_lost test_wrong
    judge_owed_runs >"$tmp/once/count"
    test "$(cat "$tmp/once/said")" = "$(printf '%s\n' 'scan test_good' 'pass test_good' 'scan test_died' 'scan test_lost' 'scan test_wrong' 'pass test_lost' 'alone test_wrong' 'alone test_died')"
    grep -q '2 suites judged by their one run under leaks, 2 run again' "$tmp/once/count"
    rm -rf "${tmp:?}/once"
)

# The motion capture scan may overlap the normal pass only on a
# headless runner without an isolated timing measurement pending.
(
    . scripts/leak_workers.sh
    TIER=leaks JOBS=3 AE3D_CI_GPU=0 leak_dir="$tmp"
    leak_one() { echo "$1" >>"$tmp/capture-scans"; }
    isolated=test_engine_voice
    start_early_leak test_combat_takes
    test -z "$early_leak_pid"
    isolated=""
    start_early_leak test_combat_takes
    wait "$early_leak_pid"
    start_early_leak test_combat_takes
    test "$(cat "$tmp/capture-scans")" = test_combat_takes
    rm -f "$tmp/capture-scans"
)

# A completed sweep releases its slot to the next eligible suite. Keep
# its failed report and run each suite exactly once, even on re-entry.
(
    . scripts/leak_workers.sh
    TIER=leaks JOBS=3 AE3D_CI_GPU=0 leak_dir="$tmp"
    leak_one() {
        echo "$1" >>"$tmp/reused"
        if [ "$1" = test_balance ]; then
            echo "1 leak for 64 total leaked bytes" >"$tmp/balance-report"
            return 1
        fi
    }
    in_pool() {
        shift
        for target in "$@"; do leak_one "$target"; done
    }
    start_early_leak test_balance
    wait "$early_leak_pid" || true
    isolated=test_engine_voice start_early_leak test_shallow
    test "$early_leak_name" = test_balance
    start_early_leak test_shallow
    wait "$early_leak_pid"
    start_early_leak test_envimage
    wait "$early_leak_pid"
    start_early_leak test_turn_spot
    wait "$early_leak_pid"
    start_early_leak test_balance
    run_leak_pool test_balance test_other test_turn_spot test_envimage test_shallow
    test "$(cat "$tmp/reused")" = "$(printf '%s\n' test_balance test_shallow test_envimage test_turn_spot test_other)"
    test "$(cat "$tmp/balance-report")" = "1 leak for 64 total leaked bytes"
)

# Exercise the real two-slot pool. A must remain busy until B proves
# the early sweep's slot has been reused. A serial pool cannot do this.
(
    . scripts/leak_workers.sh
    . scripts/worker_pool.sh
    export leak_dir="$tmp" RUN_LIMIT=10 LEAK_BACKENDS=vulkan
    JOBS=2
    bounded() {
        local tries=120
        if [ "$5" = ./build/worker_a ]; then
            touch "$leak_dir/worker-release"
            until [ -f "$leak_dir/worker-joined" ]; do
                tries=$((tries - 1))
                [ "$tries" -gt 0 ] || return 1
                sleep 0.05
            done
            echo reused
        else
            touch "$leak_dir/worker-joined"
        fi
    }
    export -f bounded
    early_leak_name=test_knockdowns
    (
        for ((i=0; i<120; i++)); do
            [ ! -f "$leak_dir/worker-release" ] || exit 1
            sleep 0.05
        done
        exit 2
    ) &
    early_leak_pid=$!
    run_leak_pool worker_a test_knockdowns worker_b
    grep -Fxq reused "$tmp/worker_a.out"
    grep -Fxq "1 leak for 80 total leaked bytes" "$tmp/test_knockdowns.out"
)

# A second stream drive writes only inside its private directory, while
# leaks launches the binary from the real build tree.
(
    . scripts/leak_workers.sh
    TIER=leaks
    leak_dir="$tmp"
    JOBS=2
    AE3D_CI_GPU=0
    LEAK_BACKENDS=both
    RUN_LIMIT=300
    original="$PWD"
    bounded() {
        test "$PWD" = "$tmp/stream" && test -d build &&
        test "$5" = "$original/build/test_stream" && echo isolated
    }
    start_early_leak test_stream
    wait "$early_leak_pid"
    grep -Fxq isolated "$tmp/test_stream.out"
    test "$PWD" = "$original"
)

# Keep shader scratch local to the worker, never race a fixture writer.
(
    . scripts/leak_workers.sh
    TIER=leaks
    leak_dir="$tmp"
    JOBS=2
    AE3D_CI_GPU=0
    unset AE3D_GPU_WRITE_GOLDEN
    leak_one() { echo "$TMPDIR" >"$tmp/$1.out"; }
    TMPDIR="$tmp"
    for shader in test_gpu_sky test_gpu_ssao test_gpu_upscale; do
        AE3D_GPU_WRITE_GOLDEN=1 start_early_leak "$shader"
        test -z "$early_leak_pid"
        start_early_leak "$shader"
        wait "$early_leak_pid"
        test "$(cat "$tmp/$shader.out")" = "$tmp/$shader"
        test "$TMPDIR" = "$tmp"
        early_leak_pid=""
    done
    start_early_leak test_balance
    wait "$early_leak_pid"
    test "$(cat "$tmp/test_balance.out")" = "$tmp"
    early_leak_pid=""
    AE3D_DETERMINISM_TRAIL="$tmp/shared" start_early_leak test_determinism
    test -z "$early_leak_pid"
    unset AE3D_DETERMINISM_TRAIL
    start_early_leak test_determinism
    wait "$early_leak_pid"
    test "$(cat "$tmp/test_determinism.out")" = "$tmp"
)

# The pool can finish with a partial file or without creating one. Never
# let an incomplete report or retry turn a real finding into a pass.
(
    . scripts/read_leak_report.sh
    leak_dir="$tmp"
    calls=0
    clean="0 leaks for 0 total leaked bytes"
    lost="1 leak for 128 total leaked bytes"
    leak_one() {
        calls=$((calls + 1))
        printf '%s\n' "$reply" >"$leak_dir/$1.out"
        return 1
    }
    printf '%s\n' "$clean" >"$tmp/clean.out"
    read_leak_report clean
    test "$report" = "$clean"
    test "$leak_roots $leak_cycles" = "0 0"
    printf '%s\n' "$lost" >"$tmp/finding.out"
    read_leak_report finding
    test "$report" = "$lost"
    # A second summary alone still requires the final verdict, even
    # when there are no root stacks to attribute.
    printf '%s\n' "Process 1: $lost." "Process 2: $clean." >"$tmp/finding.out"
    read_leak_report finding
    test "$report" = "$clean"
    test "$leak_roots $leak_cycles" = "0 0"
    printf '%s\n' 'no valid summary here: total leaked bytes' >"$tmp/finding.out"
    if read_leak_report finding; then exit 1; fi
    test "$calls" = 0
    # The last complete summary wins. Only frames 0 through 4 on a
    # complete ROOT LEAK count, once per stack. Count cycles separately.
    printf '%s\n' "Process 1: $clean. Process 2: $lost." \
        'STACK OF ROOT LEAK' '4 finding' '1 finding' '====' \
        'STACK OF ROOT LEAK' '0 framework' '5 finding' '====' \
        'STACK OF ROOT CYCLE' '1 finding' '====' \
        'STACK OF ROOT LEAK' '3 finding' >"$tmp/finding.out"
    read_leak_report finding
    test "$report" = "$lost"
    test "$leak_roots $leak_cycles" = "1 1"
    printf '%s\n' 'STACK OF ROOT LEAK' >"$tmp/partial.out"
    if read_leak_report partial; then exit 1; fi
    test "$calls" = 0
    reply="$clean"
    read_leak_report absent
    test "$report" = "$clean"
    printf '%s\n' 'attach failed' >"$tmp/retry.out"
    reply="$lost"
    read_leak_report retry
    test "$report" = "$lost"
    test "$(cat "$tmp/retry.out.first")" = 'attach failed'
    reply="no summary"
    if read_leak_report missing; then exit 1; fi
    test "$calls" = 3
)

# Successful suites supply the cross-platform trail, even when an
# unrelated suite fails. A partial output never substitutes for a pass.
# A run on both backends is OpenGL's to report only where every check it names
# is OpenGL's: a Vulkan check beside them, or a crash that names none, fails
# the run (#2085).
(
    set +e   # as ci.sh runs: a suite that fails is what this reads
    mkdir -p "$tmp/both/build"
    BUILD_DIR="$tmp/both"
    sed -n '/^gl_alone() {/,/^}/p; /^run_suite() {/,/^}/p; /^suite_notes() {/,/^}/p' ci.sh > "$BUILD_DIR/runner.sh"
    cd "$BUILD_DIR"
    . ./runner.sh
    # A note may be first or follow other output. Only a prefix at
    # the start of a line is kept.
    [ -z "$(suite_notes $'quiet\n  ci: indented\nno ci: prefix')" ] || exit 1
    [ "$(suite_notes $'ci: one\nnoise\nci: two')" = $'        | one\n        | two' ] || exit 1
    [ "$(suite_notes $'noise\nci: last')" = '        | last' ] || exit 1
    RUN_LIMIT=60
    FRAMES=1
    bounded() { shift; "$@"; }
    died_on() { :; }
    suite_failure() { :; }
    trace_heap() { :; }
    trace_crash() { :; }
    fail() { said="$reporting"; }
    judged() {   # judged <what the suite prints> <reporting as it fails>
        printf '#!/usr/bin/env bash\nprintf "%%b" "%s"\nexit 1\n' "$1" > build/test_both
        chmod +x build/test_both
        reporting=1
        said=none
        run_suite test_both both
        [ "$said" = "$2" ] || { echo "a run on both backends that said '$1' failed with reporting=$said, not $2" >&2; exit 1; }
    }
    judged '  FAIL gl: the frames agree\n' 1
    judged '  FAIL gl: the frames agree\n  FAIL the lamp reaches the vulkan frame\n' 0
    judged 'native crash, signal 11\n' 0
    # Test the zero-status path too, including the last unterminated line.
    reporting=0
    bounded() { printf '%s' "$sample"; }
    memory_sound() { return 0; }
    pass() { said=pass; }
    skip() { said=skip; }
    for sample in $'noise\nsuite: all checks passed' $'suite: SKIP unavailable' $'FAIL\nSKIP' '' ; do
        said=none
        run_suite test_both both
        case "$sample" in
            *passed) test "$said" = pass || exit 1 ;;
            *unavailable) test "$said" = skip || exit 1 ;;
            *) test "$said" = 0 || exit 1 ;;
        esac
    done
    rm -f runner.sh runs build/test_both
    rmdir build
)
rmdir "$tmp/both"

(
    . <(sed -n '/^run_example() {/,/^}/p' ci.sh)
    EXAMPLE_FRAMES=10
    RUN_LIMIT=300
    bounded() {
        [ "$1" = 300 ] && [ "$2" = "./build/$example" ] || exit 1
        bash -c '[ "$AE3D_FRAMES" = 10 ] && [ "${AE3D_CROWD:-unset}" = "$1" ]' bash "$want"
    }
    unset AE3D_CROWD
    example=horde_strike want=24 run_example horde_strike
    example=zombie_city want=unset run_example zombie_city
    export AE3D_CROWD=75
    example=horde_strike want=75 run_example horde_strike
)

(
    root="$PWD"
    export AE3D_CI_TRAIL_DIR="$tmp/trails"
    BUILD_DIR="$tmp/trails"
    mkdir -p "$BUILD_DIR/build"
    sed -n '/^run_suite() {/,/^}/p' ci.sh > "$BUILD_DIR/runner.sh"
    cd "$BUILD_DIR"
    . ./runner.sh
    RUN_LIMIT=60
    FRAMES=1
    bounded() { shift; "$@"; }
    pass() { :; }
    fail() { exit 1; }
    memory_sound() { return 0; }
    printf '%s\n' '#!/usr/bin/env bash' 'echo physics > "$AE3D_DETERMINISM_TRAIL"' 'echo all checks passed' > build/test_determinism
    printf '%s\n' '#!/usr/bin/env bash' 'echo anim > "$AE3D_ANIM_TRAIL"' 'echo all checks passed' > build/test_net_anim
    chmod +x build/test_*
    run_suite test_determinism both
    run_suite test_net_anim both
    test -s physics
    test -s anim
    test -z "${AE3D_DETERMINISM_TRAIL:-}${AE3D_ANIM_TRAIL:-}"
    mv build/test_determinism build/saved
    mv build/test_net_anim build/again
    bash "$root/scripts/ci_trails.sh" trail
    printf 'physics\nanim\n' > expected
    cmp expected trail
    mv anim anim.part
    echo truncated > anim.part
    mv build/again build/test_net_anim
    bash "$root/scripts/ci_trails.sh" trail
    cmp expected trail
    rm -f anim
    printf '%s\n' '#!/usr/bin/env bash' 'echo partial > "$AE3D_ANIM_TRAIL"' 'exit 1' > build/test_net_anim
    if bash "$root/scripts/ci_trails.sh" failed || [ -e failed ]; then exit 1; fi
    printf '%s\n' '#!/usr/bin/env bash' 'echo incomplete > "$AE3D_ANIM_TRAIL"' 'echo could not write the trail' 'echo all checks passed' > build/test_net_anim
    if bash "$root/scripts/ci_trails.sh" failed || [ -e failed ]; then exit 1; fi
    rm -f expected trail physics anim.part anim.retry anim.log runs runner.sh build/saved build/test_net_anim
    rmdir build
    cd "$root"
    rmdir "$BUILD_DIR"
)

# A suite that passes but reads memory it does not own fails; one that was
# not asked, or read on another system, passes as it did.
(
    mkdir -p "$tmp/memory/bin"
    sed -n '/^memory_env() {/,/^}/p; /^memory_sound() {/,/^}/p' ci.sh > "$tmp/memory/sound.sh"
    . "$tmp/memory/sound.sh"
    TIER=suites
    RUN_LIMIT=60
    ci_host_os=Linux
    bounded() { shift; "$@"; }
    have_valgrind() { return 0; }
    printf '%s\n' '#!/usr/bin/env bash' 'if [ -n "${AE3D_EDGES_ONLY:-}" ]; then echo "==1== Invalid read of size 4"; exit 99; fi' 'exit 0' > "$tmp/memory/bin/valgrind"
    chmod +x "$tmp/memory/bin/valgrind"
    PATH="$tmp/memory/bin:$PATH"
    if report="$(memory_sound test_feet_edges)"; then exit 1; fi
    [[ "$report" == *"Invalid read of size 4"* ]]
    memory_sound test_knockdowns >/dev/null
    test -z "$(memory_sound test_items)"
    if (bounded() { return 127; }; memory_sound test_knockdowns >/dev/null); then exit 1; fi
    ci_host_os=Darwin
    test -z "$(memory_sound test_feet_edges)"
    rm -f "$tmp/memory/bin/valgrind" "$tmp/memory/sound.sh"
    rmdir "$tmp/memory/bin" "$tmp/memory"
)

# A high fps from an incomplete run must never win the comparison.
(
    root=$PWD
    mkdir -p "$tmp/sampling/build"
    cd "$tmp/sampling"
    cat >build/test_scene <<'SCENE'
#!/usr/bin/env bash
echo "perf backend=${BACKEND:-vulkan} frames=${MEASURED:-16} fps=120 gpu_shadow_ms=2 gpu_scene_ms=3 gpu_post_ms=1 cpu_ms=4 update_ms=1 draws=45"
echo "perf stages sky=0.1 opaque=2 occlusion=0.2 transparent=0.5"
exit "${FAIL_AFTER:-0}"
SCENE
    chmod +x build/test_scene
    export AE3D_PERF_RUNS=1 AE3D_PERF_FRAMES=20 AE3D_PERF_FROM=4
    unset BACKEND MEASURED FAIL_AFTER
    report="$(bash "$root/scripts/perf.sh" test_scene)"
    [[ "$report" == *"| test_scene | 120 | 3.00 |"* ]]
    for bad in FAIL_AFTER=1 BACKEND=opengl MEASURED=15 AE3D_PERF_FROM=20; do
        if env "$bad" bash "$root/scripts/perf.sh" test_scene >/dev/null 2>&1; then
            echo "perf.sh accepted $bad" >&2
            exit 1
        fi
    done
    rm -f build/test_scene
    rmdir build
    cd "$root"
    rmdir "$tmp/sampling"
)

# A fixture a program names is in the repository. One written by its generator
# and left untracked passes where it was written and fails half an hour into
# every leg. Files named for not being there (missing, none, no_such) are the
# tests of that.
(
    git ls-files >"$tmp/tracked"
    git grep -ohE '"(tests/fixtures|assets|examples)/[A-Za-z0-9_./-]+\.[a-z0-9]+"' -- 'tests/*.ae' 'tools/*.ae' 'examples/*.ae' |
        tr -d '"' | grep -vE '/(missing|none|no_such[a-z_]*)\.[a-z0-9]+$' | sort -u >"$tmp/named"
    [ -s "$tmp/named" ]
    if grep -vxFf "$tmp/tracked" "$tmp/named" >"$tmp/absent"; then
        echo "named by a test, a tool or an example and not in the repository:" >&2
        cat "$tmp/absent" >&2
        rm -f "$tmp/tracked" "$tmp/named" "$tmp/absent"
        exit 1
    fi
    rm -f "$tmp/tracked" "$tmp/named" "$tmp/absent"
)

# A suite says "all checks passed" when it has: ci.sh takes a run that ends
# well without those words for a failure, or for a skip where a backend was
# missing, and either is found out only once the suite is built and run.
(
    git grep -L 'all checks passed' -- 'tests/test_*.ae' >"$tmp/unsaid" || true
    if [ -s "$tmp/unsaid" ]; then
        echo "suites that never say \"all checks passed\", which ci.sh counts a pass by:" >&2
        cat "$tmp/unsaid" >&2
        rm -f "$tmp/unsaid"
        exit 1
    fi
    rm -f "$tmp/unsaid"
)
