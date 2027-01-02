#!/usr/bin/env bash
# Build and run everything: the native layer, every module, every test suite and
# every example.
#
# Examples need a window, so they are driven for a bounded number of frames via
# AE3D_FRAMES and are skipped where no display is available.
#
#   ./ci.sh

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

FRAMES="${AE3D_CI_FRAMES:-30}"
# The examples are a build-and-run smoke test: does each one start, render and
# survive a few frames without crashing. That is answered in the first handful
# of frames -- init, the first draw, the loop settling -- and the behaviour and
# look of the engine are proved at depth elsewhere, by the test suites and by
# the demo scene's own critique, neither of which this touches. Two examples are
# heavy per frame on the software rasteriser a headless runner falls back to
# (sand alone spent minutes of a nine-minute run at
# thirty frames each); a smoke depth of ten keeps the coverage and gives that
# time back.
EXAMPLE_FRAMES="${AE3D_CI_EXAMPLE_FRAMES:-10}"

# The size suites and examples draw at. A runner has no GPU, and a software
# rasteriser is billed for every pixel it shades: the same run at a quarter of
# the width and a quarter of the height does every frame, every draw and every
# branch of the shader for a sixteenth of the work. Three examples were 68% of
# this file's wall time on Linux for that reason alone.
#
# Benchmarks are exempt: what they measure is the cost of a frame, and a frame
# is a size.
export AE3D_WIDTH="${AE3D_CI_WIDTH:-320}"
export AE3D_HEIGHT="${AE3D_CI_HEIGHT:-180}"
# Every frame is still drawn; none of them reaches a screen. On a runner with a
# display this file used to open and close dozens of windows, each one a chance
# to take focus from whatever else the machine was doing, and none of them was
# ever looked at -- what the examples are judged on comes back over the channel.
export AE3D_HIDDEN="${AE3D_HIDDEN:-1}"
failures=0
skipped=0

step() { printf '\n== %s\n' "$1"; }
# The macOS leak pass prints another result for every binary. Keep the
# optional label in this shell instead of forking once per result.
report_result() {
    local suffix=''
    if [ "$reporting" = 1 ]; then suffix=' (OpenGL, not gating)'; fi
    printf '%s%s\n' "$1" "$suffix"
}
pass() { report_result "   ok    $1"; }
fail() {
    if [ "$reporting" = 1 ]; then
        printf '   gl    %s (OpenGL, not gating)\n' "$1"
        gl_reported=$((gl_reported + 1))
        return
    fi
    printf '   FAIL  %s\n' "$1"
    failures=$((failures + 1))
}
skip() { report_result "   skip  $1 ($2)"; skipped=$((skipped + 1)); }

# OpenGL gates nothing (#1129): ae3d is Vulkan only for now, DirectX and
# Metal next, and OpenGL gets no work. With AE3D_CI_GL=report (the default)
# a suite that touches OpenGL runs twice: on Vulkan alone (AE3D_BACKENDS=
# vulkan), which gates, and on OpenGL, whose results are printed and do
# not fail the run -- `reporting` set, fail() lists the check as "gl" and
# counts it apart. AE3D_CI_GL=gate runs everything as before, OpenGL
# gating with the rest.
CI_GL="${AE3D_CI_GL:-report}"
case "$CI_GL" in
    report|gate) ;;
    *) echo "ci: unknown AE3D_CI_GL '$CI_GL' (report or gate)" >&2; exit 2 ;;
esac
reporting=0
gl_reported=0
touches_gl() {   # touches_gl <source>: whether a suite draws through OpenGL at all
    # On macOS every potential single-run leak scan also checks this.
    # Keep the line boundary and exclude names like ae3d.gltf.
    local body imports=$'(^|\n)import ae3d[.](gl|offscreen)([^[:alnum:]_]|$)'
    body=$(<"$1") || return 1
    [[ $body == *API_GL* || $body =~ $imports ]]
}
# The backends a suite's reported OpenGL run takes: OpenGL alone, but both
# for the suite that holds the two to each other.
gl_backends_for() {   # gl_backends_for <name>
    case "$1" in test_backend_parity) printf 'both' ;; *) printf 'opengl' ;; esac
}

# Whether a run on both backends failed on OpenGL's checks alone: every
# check it names is a "gl: ..." one. Any other, or none named (it crashed or
# hung), is not OpenGL's to report: it fails the run (#2085).
gl_alone() {   # gl_alone <output>
    grep -q 'FAIL gl: ' <<< "$1" && ! grep 'FAIL ' <<< "$1" | grep -qv 'FAIL gl: '
}

# The host is constant across suites. A display server may appear
# later in a job, so keep checking the environment on Linux.
ci_host_os="$(uname -s)"
have_display() {
    case "$ci_host_os" in
        Darwin) return 0 ;;
        MINGW*|MSYS*|CYGWIN*|Windows_NT) return 0 ;;
        *) [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ] ;;
    esac
}

# What a run covers (#511). ./ci.sh with no tier -- the gate on the machine a
# change is written on -- runs everything. A runner runs the tier its
# platform is there for, named in the workflow's matrix, since each of the
# three is paid for by the minute and almost all of a minute is compiling:
#   full      Linux: suites and apps below, on one machine
#   suites    Linux: every suite, the Vulkan validation layer, the checks of
#             what is generated from the tree, the benchmarks' smoke run
#   apps      Linux: the examples and the editor
#   leaks     macOS: every suite, each held to `leaks`
#   platform  Windows: the suites over code that differs by platform --
#             sockets, threads, files and formats, float rounding, scripts
# The showcase scenes are the local gate's (scripts/ci_scenes.sh); a runner
# runs them only with AE3D_CI_SCENES=1.
TIER="${AE3D_CI_TIER:-all}"
case "$TIER" in
    all|full|suites|apps|leaks|platform) ;;
    *) echo "ci: unknown AE3D_CI_TIER '$TIER' (all, full, suites, apps, leaks or platform)" >&2; exit 2 ;;
esac
SCENES="${AE3D_CI_SCENES:-}"
[ "$TIER" = all ] && SCENES=1
# A tier split over several runners at once (AE3D_CI_SHARD=k/n, the
# workflow's matrix, #710): almost all of a runner's minutes are compiling,
# so n runners each building a share finish in about a share of the time.
# The first suite shard owns one-off checks. The rest share benchmarks.
# Both apps runners build examples, leaving less on the editor runner.
SHARD="${AE3D_CI_SHARD:-0/1}"
SHARD_INDEX="${SHARD%/*}"
SHARD_COUNT="${SHARD#*/}"
case "$SHARD_INDEX/$SHARD_COUNT" in
    [0-9]/[1-9]|[0-9][0-9]/[1-9]|[0-9]/[1-9][0-9]) ;;
    *) echo "ci: AE3D_CI_SHARD '$SHARD' is not k/n" >&2; exit 2 ;;
esac
if [ "$SHARD_INDEX" -ge "$SHARD_COUNT" ]; then
    echo "ci: AE3D_CI_SHARD '$SHARD' names no shard of $SHARD_COUNT" >&2
    exit 2
fi
first_shard() { [ "$SHARD_INDEX" = 0 ]; }

# Run 50297828800 spent 424 seconds on knockdowns and 640 under leaks
# on macos-4. Keep its deterministic seed sweep intact, then divide the
# five independent landing variants across two Intel workers.
# Both the ordinary process and leaks inherit the same batch.
case "$TIER:$SHARD" in
    leaks:3/4|leaks:3/5) export AE3D_KNOCK_BATCH=1 ;;
    leaks:1/4|leaks:4/5) export AE3D_KNOCK_BATCH=2 ;;
    *) unset AE3D_KNOCK_BATCH ;;
esac
# On run 50433086642 the balance sweep took 440 s plus 769 s under
# leaks, partially overlapped. Send the 100 base knockdowns to the
# other Intel worker. Keep the 300 landing cases and behaviours together.
case "$TIER:$SHARD" in
    leaks:3/4) export AE3D_BALANCE_BATCH=1 ;;
    leaks:2/4) export AE3D_BALANCE_BATCH=2 ;;
    *) unset AE3D_BALANCE_BATCH ;;
esac
# Rotate optimised examples separately. The editor runner gets two in
# five of each group. Scenes need all the examples on their own runner.
example_sources() {
    local example turn mine normal=0 optimised=0
    for example in examples/*.ae examples/docs/*.ae tools/anim_showcase.ae tools/plaza_showcase.ae tools/people_plaza.ae tools/anim_viewer.ae; do
        # Examples/docs may be empty. Explicit tools must still fail
        # the build if a required source disappears.
        case "$example" in examples/docs/\*.ae) continue ;; esac
        mine=0
        if [ "$SHARD_COUNT" -gt 1 ] && [ -z "$SCENES" ]; then
            if grep -q '^// ci: optimised' "$example"; then
                turn=$optimised
                optimised=$((optimised + 1))
            else
                turn=$normal
                normal=$((normal + 1))
            fi
            case $((turn % 5)) in 1|3) mine=1 ;; esac
        fi
        if [ "$mine" = "$SHARD_INDEX" ]; then echo "$example"; fi
    done
}

benchmark_sources() {
    local bench mine turn=0
    for bench in benchmarks/bench_*.ae; do
        [ -e "$bench" ] || continue
        mine=0
        if [ "$SHARD_COUNT" -gt 1 ]; then
            mine=$((turn % (SHARD_COUNT - 1) + 1))
        fi
        turn=$((turn + 1))
        if [ "$mine" = "$SHARD_INDEX" ]; then echo "$bench"; fi
    done
}

editor_shard() { [ "$SHARD_COUNT" = 1 ] || [ "$SHARD_INDEX" = 1 ]; }
# The first shard's regular assignments. The layer runs on the same
# worker as each suite, including the two long reruns assigned below.
ONCE_SUITES="test_fog test_overlay test_scene2d test_pageshapes test_aevg test_hud_layout test_hud_vector test_menu_scroll test_damage test_backend_parity test_gi
    test_ray_shadows test_ray_occlusion test_determinism test_pick test_pick_crowd test_view test_pushers"
in_tier() {   # in_tier <tier>...: whether this run covers any of them
    [ "$TIER" = all ] && return 0
    for wanted in "$@"; do
        [ "$TIER" = "$wanted" ] && return 0
        # Linux's share is two runners at once on the workflow, suites and
        # apps, each about half of what one runner took end to end; full is
        # the same share on one machine.
        if [ "$TIER" = full ]; then
            case "$wanted" in suites|apps) return 0 ;; esac
        fi
    done
    return 1
}
PLATFORM_SUITES="test_power test_net test_net_authority test_net_budget test_net_delta
    test_net_events test_net_fields test_net_handover test_net_horde
    test_net_sight test_net_udp test_net_anim test_fdlibm test_players test_agent test_agent_net
    test_jobs test_assets test_obj_cache test_image_decode test_gltf
    test_loader test_scene_io test_font test_determinism test_gmath
    test_script test_audio_dsp test_heightfield test_overlap test_usable_actions test_settings
    test_camera_slide"
# The suites that draw: each needs a window, a GL context or a Vulkan device,
# and says SKIP where there is none. The macOS and Windows runners have none
# (run 36919172954: these 61 skipped on macOS), so there each was built --
# the whole engine compiled again, four of the macOS job's minutes in all --
# to print SKIP and be held to `leaks` on the way out. AE3D_CI_GPU=0, which the
# workflow sets on those runners, builds none of them. A suite left off this
# list is built and skips as before: forgetting one costs time, not coverage.
# These eleven have no checks without Vulkan. In macOS run 52683512570
# six of the first eight spent 34 s under leaks and glossy_reflections
# and grass_leaf spent another 6 s and 4 s. Mixed CPU/GPU suites like
# test_television still run on hosts without a driver. The CPU mip bias
# checks run in test_scene_io, saving a separate build on those hosts.
GPU_SUITES="test_cluster_prepass test_direct_light test_mesh_swap test_ray_records
    test_second_scene test_smoke_light test_spray_sky test_view_rays
    test_glossy_reflections test_grass_leaf test_mip_bias
    test_gpu_fxaa test_scene2d test_pageshapes test_aevg test_frame_limits test_frame_cap test_shadow_resolution test_display_modes test_taa_detail test_upscale_time test_pick test_pick_crowd test_view test_views_together test_one_gather test_denoiser test_upscale_absent test_engine_view test_agent_pick test_agent test_agent_attached test_agent_components test_agent_explain test_anisotropy test_blocks test_cutout_far test_batch test_tile_breakup test_ground_bounce test_heat_haze test_hot_air test_lens test_water_sky test_water_light test_surface_maps test_vertex_colour test_ground_layers test_topcoat test_streaks test_decals test_clearcoat test_grain test_reflection_probes test_blender_lights test_fade_section test_outline test_screen_stage test_volumetric_fog test_colour_grade test_clouds test_parallax test_motion_blur
    test_agent_checkpoint test_agent_net test_agent_record test_backend_parity test_batching test_canvas
    test_blackhole test_camera_collision test_caustics test_character test_cluster_cut
    test_creatures test_wakes test_ribbons test_heightfield_drawn test_time test_viewmodel test_sky_palette test_quality test_fog_height test_instance_uploads test_crowd_ecs test_crowd_render test_crowd_render_scale
    test_culling test_damage test_dent test_depth_clear test_depth_precision test_depth_proxy test_device_crowd
    test_dlss test_ecs_render test_engine_shadows test_engine_skybox
    test_crowd_prepass test_lamps_in_gloss test_passes_apart test_plain_pixels test_wet_road
    test_figure test_fly_look test_fog test_gameobjects test_gi test_gltf_crowd test_hdr test_hierarchy
    test_hud_layout test_hud_vector test_fonts test_menu_scroll test_framebuffer_scale test_impostor test_instance_colours test_instance_positions test_interpolation
    test_instance_streams test_instances test_lamp_clusters test_mirror test_texture_stream
    test_camera_path test_cpucanvas_drawn test_environment test_lit_hooks_drawn test_world_text
    test_lamp_shadows test_dim_lamps test_lights test_mesh_edit test_model_mesh
    test_motion test_offscreen test_overlay test_particles_drawn test_gpu_particles test_physics
    test_ray_occlusion test_ray_occlusion_moving test_ray_shadows test_ray_reflections test_mirror_pictures test_readback_buffers test_start
    test_render test_render_scale test_scene_hold test_scene_look test_shading_isolation
    test_shading_knobs test_shadow_batches test_shadow_cascades test_sky_light
    test_shadows test_skinned_render test_specular_occlusion test_diffuse_transmission test_porosity test_wet_roughness test_probes_still test_ssr test_taa test_texture_swap
    test_trace test_velocity test_vk_fence_wait test_vk_mesh test_written_mesh test_device_memory test_vk_msl test_weather test_shelter_drawn test_splashes test_smoke_drawn test_pool_waves test_small_clouds
    test_emissive test_alpha_mask test_wind test_grass test_grass_wet test_cloud_shadows test_hidden_size test_hud_hold test_agent_console test_agent_script test_agent_until test_agent_world test_instance_cull test_instance_lod test_far_impostor test_hlod test_stream_drive test_texture_release test_vk_prepass test_contact_history test_vk_rings test_vk_stages test_instance_still test_pose_bank_sets test_posed_levels test_host_framebuffer test_glpass test_vkpass test_neural_drawn test_mtlpass test_vk_host_target test_vk_native_window test_pipeline_cache test_start_uploads test_impostor_copse test_pushers"
suite_sources() {   # the suites this tier, and this shard of it, builds and runs
    local turn=0 suite name mine checksum byte i platform gpu once
    # Match whole suite names even across newlines. The Mac shards list
    # both the CPU and drawn sets, so keep both passes in this shell.
    printf -v platform ' %s ' $PLATFORM_SUITES
    printf -v gpu ' %s ' $GPU_SUITES
    printf -v once ' %s ' $ONCE_SUITES
    # The fixed prefix gives every macOS path the same initial hash.
    # The hash at the suffix varies, but its bytes need converting only once.
    local prefix=tests/test_ suffix=.ae seed=2166136261
    local -a tail_bytes
    if [ "$TIER" = leaks ]; then
        for ((i=0; i<${#suffix}; i++)); do
            printf -v byte '%d' "'${suffix:i:1}"
            tail_bytes[i]=$byte
        done
        for ((i=0; i<${#prefix}; i++)); do
            printf -v byte '%d' "'${prefix:i:1}"
            seed=$(( ((seed ^ byte) * 16777619) & 0xffffffff ))
        done
    fi
    for suite in tests/test_*.ae; do
        name=${suite##*/}
        name=${name%.ae}
        # The Mac-only leak matrix would build and scan a compile-time
        # SKIP. In 26 runs through 50502715981 the scan alone took a
        # median 4 s. The Linux suite still resolves both EGL commands.
        if [ "$TIER" = leaks ] && [ "$name" = test_gl_toolkit_proc ]; then continue; fi
        if [ "$TIER" = platform ]; then
            case "$platform" in *" $name "*) ;; *) continue ;; esac
        fi
        if [ "${1:-}" = drawn ]; then
            case "$gpu" in *" $name "*) ;; *) continue ;; esac
        elif [ "${AE3D_CI_GPU:-1}" = 0 ]; then
            case "$gpu" in *" $name "*) continue ;; esac
        fi
        if [ "$SHARD_COUNT" -gt 1 ]; then
            if [ "$TIER" = suites ] && [ "$SHARD_COUNT" = 6 ]; then
                # The suites of a minute and more, each on a leg of its own
                # choosing: the longest first, each to the leg with the
                # least to do, by what they took in 08a5f50c's run with
                # their validation pass (GI 479 s, knockdowns 239). In the
                # rotation a few new suites moved them all one leg on: the
                # legs took 23 to 42 min, and with nine suites more would
                # have taken 26 to 45. Placed so, 33 to 35. The rest are
                # seconds each and take their turns.
                # Run 52878581960 left 106 s on the third leg for the
                # recording benchmark and the tests after it. Grass (171 s)
                # goes to the fourth, pose bank sets (149 s) to the sixth.
                # Both had over eight minutes left in 52874566346.
                # In 53282443040 the sixth reached the 54 minute limit
                # during bench_shadow. Split two of its longest runs
                # between the second (2005 s) and fourth (2186 s).
                # Keep the rotation of the short tests unchanged.
                case "$name" in
                    # The first leg also reached its limit in 53282443040,
                    # in the ray probes after validation. GPU signal (222 s)
                    # and far impostor (237 s) need no extra validation pass.
                    test_backend_parity|test_ssr) mine=0 ;;
                    test_gpu_signal) mine=1 ;;
                    test_far_impostor) mine=2 ;;
                    # In 53118346494 GI took 258 s and 261 s under the
                    # layer. Its leg timed out in the benchmarks. Run
                    # glossy reflections (182 s) on the third leg and
                    # lamps in gloss (155 s, below) on the fifth (#2295).
                    test_gi|test_posed_levels) mine=1 ;;
                    test_glossy_reflections) mine=2 ;;
                    test_mesh_simplify|test_particles_drawn|test_lamp_shadows|test_impostor_copse) mine=2 ;;
                    test_grass|test_hlod) mine=3 ;;
                    test_ray_occlusion_moving|test_stream_drive|test_vk_prepass|test_batching) mine=3 ;;
                    # In 53306525978 the fifth timed out while the
                    # fourth finished with 852 s to spare. Both passes
                    # of the drawn hooks took 100 s on the fifth.
                    test_lit_hooks_drawn) mine=3 ;;
                    test_knockdowns) mine=4 ;;
                    test_vk_stages|test_weather) mine=5 ;;
                    test_balance|test_exposure|test_pose_bank_sets) mine=5 ;;
                    test_cpucanvas_drawn|test_surface_flow|test_camera_slide) mine=5 ;;
                    *) mine=-1 ;;
                esac
                if [ "$mine" -ge 0 ]; then
                    if [ "$mine" = "$SHARD_INDEX" ]; then echo "$suite"; fi
                    continue
                fi
            fi
            case "$once" in
                *" $name "*) first_shard || continue ;;
                *)
                    # The suites' first shard has the steps that run once as
                    # well -- the type-check, the validation layer's and the
                    # probes' reruns -- and takes no turn of
                    # the rest. With one suite in seven besides it was the
                    # tier's longest runner (10 to 11 minutes against 5 to
                    # 8); with one turn in a cycle where every other shard
                    # took four it was still: 51.5 minutes of its step's 54
                    # on main (run 49212783351) against 31 to 35 for the
                    # others, and a runner 1.3 times slower was cut off at 54
                    # in its benchmarks (#1483's run 49231047668; test_agent
                    # alone, one of its turns, 9 to 12 minutes). A tier
                    # without those steps (the leaks', whose first shard ran
                    # 5 minutes to the second's 10 on a third of the suites)
                    # goes round them all.
                    if [ "$TIER" = leaks ]; then
                        # macOS caches belong to individual shards. Inserting
                        # a suite used to move every later suite to a cold
                        # cache. Hash the path, independent of its contents.
                        # FNV-1a, 32 bits. Bash 3.2 builtins avoid spawning
                        # a process per path on every shard.
                        checksum=$seed
                        for ((i=${#prefix}; i<${#suite}-${#suffix}; i++)); do
                            printf -v byte '%d' "'${suite:i:1}"
                            checksum=$(( ((checksum ^ byte) * 16777619) & 0xffffffff ))
                        done
                        for byte in "${tail_bytes[@]}"; do
                            checksum=$(( ((checksum ^ byte) * 16777619) & 0xffffffff ))
                        done
                        # Retain the five-bucket hash so only the retired
                        # worker's suites lose their cached objects. Keep
                        # subsequent assignments explicit below.
                        if [ "$SHARD_COUNT" = 4 ] || [ "$SHARD_COUNT" = 5 ]; then
                            mine=$((checksum % 5))
                            case "$name" in
                                test_deaths) mine=4 ;;
                                test_balance)
                                    mine=2
                                    if [ "$SHARD" = 3/4 ]; then mine=3; fi ;;
                                test_knockdowns)
                                    mine=3
                                    if [ "$SHARD_COUNT" = 4 ]; then
                                        if [ "$SHARD_INDEX" = 1 ]; then mine=1; fi
                                    elif [ "$SHARD_INDEX" = 4 ]; then mine=4; fi ;;
                                # On macos-2 the isolated entity budget
                                # blocks the early SSAO heap scan. The
                                # first shard can run it beside the build.
                                test_gpu_ssao) if [ "$SHARD_COUNT" = 4 ]; then mine=0; fi ;;
                                test_gpu_sky|test_crumple) mine=1 ;;
                            esac
                            # The hash gave macos-2 2,368 s of leak runs in
                            # 67cab766c's run against 1,593 and 1,307 on the
                            # other two Intel legs, and it took 32 min to
                            # their 25 and 19. With these moved, about 1,830,
                            # 1,660 and 1,780.
                            if [ "$SHARD_COUNT" = 4 ]; then
                                case "$name" in
                                    # In runs 53128187326, 53129395731 and
                                    # 53254246067 the Arm leg finished 464,
                                    # 444 and 570 s before macos-4. Give it
                                    # one slow scan from each Intel worker
                                    # (median 89, 114 and 154 s respectively).
                                    test_walk_round_body|test_get_up_pair|test_gpu_upscale_time) mine=0 ;;
                                    # These three still cost macos-4 23, 27
                                    # and 42 s in the same runs. Keep damage
                                    # on Intel and check the car on Arm too.
                                    test_vehicle|test_vehicle_stand|test_vehicle_ground) mine=0 ;;
                                    # Warp cost 84 to 141 s under leaks in
                                    # four runs. The other Intel worker
                                    # finished 293 to 841 s earlier.
                                    test_velocity_cut) mine=3 ;;
                                    test_walk_round_car|test_warp) mine=2 ;;
                                esac
                            fi
                            if [ "$SHARD_COUNT" = 4 ] && [ "$mine" = 4 ]; then
                                # Keep deaths apart from balance. macos-3 is
                                # now Intel. In run 52106996063 stream took
                                # 102 s beside its 118 s leak scan there.
                                # Over eight merges through #1876 the Arm
                                # worker finished in 903 s at the median,
                                # against 1307 s on macos-3.
                                case "$name" in
                                    test_deaths) mine=1 ;;
                                    test_stream) mine=0 ;;
                                    *) mine=$((1 + (checksum >> 16) % 3)) ;;
                                esac
                            fi
                        else
                            mine=$((checksum % SHARD_COUNT))
                        fi
                    elif in_tier suites && [ "$TIER" != all ]; then
                        mine=$((turn % (SHARD_COUNT - 1) + 1))
                    else
                        mine=$((turn % SHARD_COUNT))
                    fi
                    turn=$((turn + 1))
                    # Keep its turn too. Motion blur ran for 141 s
                    # before the validation layer's second run.
                    case "$TIER:$SHARD_COUNT:$name" in
                        suites:6:test_motion_blur) mine=3 ;;
                        suites:6:test_lamps_in_gloss) mine=4 ;;
                        # Share Valgrind with knockdowns. Keep the turn
                        # so new suites cannot move this check elsewhere.
                        suites:6:test_feet_edges) mine=4 ;;
                    esac
                    # The determinism trail also needs test_net_anim.
                    # Keep its turn so later suites retain their cache.
                    if [ "$name" = test_net_anim ]; then mine=0; fi
                    [ "$mine" = "$SHARD_INDEX" ] || continue
                    ;;
            esac
        fi
        echo "$suite"
    done
}

# Check membership before consulting the build status. Otherwise a suite
# assigned to another worker silently skips validation on every worker.
validation_targets() {
    local name layer_sources=" ${1//$'\n'/ } "
    for name in test_fog test_overlay test_scene2d test_pageshapes test_aevg test_hud_layout test_hud_vector test_menu_scroll test_damage test_backend_parity test_gi test_pick test_pick_crowd test_view test_motion_blur test_vk_host_target test_vk_native_window test_pushers; do
        case "$layer_sources" in *" tests/$name.ae "*) ;; *) continue ;; esac
        echo "$name"
    done
}

if [ "${1:-}" = --list-validation ]; then
    if in_tier suites; then validation_targets "$(suite_sources)"; fi
    exit 0
fi

# List the real partition without building or opening a window.
if [ "${1:-}" = --list-workload ]; then
    if in_tier suites leaks platform; then suite_sources; fi
    if in_tier suites; then benchmark_sources; fi
    if in_tier apps; then
        example_sources
        if editor_shard; then echo editor/editor.ae; fi
    fi
    exit 0
fi

# A suite, example or benchmark that hangs should fail this step by name rather
# than stall the job until the runner's own six-hour limit: one did, on Linux,
# for three and a half hours, and the log said nothing at all. Not every
# platform ships coreutils' timeout, so where it is missing the run is
# unguarded, exactly as it was before.
if command -v timeout >/dev/null 2>&1; then
    bounded() { timeout "$@"; }
else
    bounded() { shift; "$@"; }
fi
RUN_LIMIT="${AE3D_CI_RUN_LIMIT:-300}"

# A shell gives 128 plus the signal for a child that was killed, and the
# message a crash leaves on its own says neither which signal nor which suite.
# Every target is built the same way and none of them depend on another, so
# they are built at once and run one at a time: builds are the whole of the
# Windows leg, where most suites skip for want of a GPU, and running in
# parallel would have several programs contending for one software rasteriser
# and report timings nobody can read.
JOBS="${AE3D_CI_JOBS:-$( (nproc || sysctl -n hw.ncpu) 2>/dev/null || echo 2 )}"
export BUILD_DIR="${TMPDIR:-/tmp}/ae3d_builds"
# The suites that may fail to build against libae3d and be built from source
# instead before the leg fails (build_one): 2 to 5 a leg do.
export FALLBACK_MOST="${AE3D_CI_FALLBACK_MOST:-10}"

. scripts/worker_pool.sh
. scripts/engine_library.sh

build_one() {   # build_one <source>: its log and its status, under BUILD_DIR
    why=""
    target=${1##*/}
    target=${target%.ae}
    # Against the engine built once as a library (engine_library), where the
    # suite can be: a second or so, where build.sh compiles the engine into
    # it again. A suite that cannot be falls back to build.sh below, the
    # library's attempt left in its .lib.log. What keeps a suite off it:
    #   contrib.* of its own: the library compiles contrib.vulkan.vk in, and
    #     the suite would compile in another, two sets of state with one
    #     handed the other's (the vehicle suites died in the library's
    #     vehicle_step on the suite's own aephysics world before aephysics
    #     was exported from the library; its consumers carry no aephysics
    #     source, so aephysics.* resolves to the library's, #1682);
    #   ae2d.* or vg: available from the submodule on a source build only;
    #   `// ci: optimised`: a suite timed against a budget, built as the
    #     engine ships, its calls into the engine inlined. A CPU-heavy
    #     suite marked `// ci: engine-optimised` only needs the library's
    #     optimised engine and can use the regular test harness.
    #     `// ci: consumer-optimised` times its own code too, but can
    #     call the engine across the library boundary;
    #   shaders missing types in the pinned library ABI (suite_routes.awk);
    #   a script it loads, which links the engine library build.sh makes.
    # Only what is classified may use the library: the suites, the
    # benchmarks' smoke tests, and the examples with the scenes' tools.
    # Local timing runs keep standalone builds.
    route=standalone
    consumer=consumer
    flags="${SUITE_CFLAGS:-}"
    if [ -n "${AE3D_CI_LIB_DIR:-}" ]; then
        case "$AE3D_CI_ROUTES" in
            *" $1="*)
                record=${AE3D_CI_ROUTES#*" $1="}
                record=${record%% *}
                route=${record%,*}
                case "${record#*,}" in
                    1) flags="" ;;
                    2) flags=""; consumer=consumer-opt ;;
                esac
                ;;
            *) echo "unclassified suite $1" >&2; echo 1 >"$BUILD_DIR/$target.status"; return 1 ;;
        esac
    elif grep -qE '^// ci: ((engine|consumer)-)?optimised' "$1"; then
        flags=""
    fi
    if [ "$route" = library ]; then
        # A terminated compiler worker cannot publish its state. Check
        # again after observing exit in case the atomic rename just won.
        while [ ! -f "$AE3D_CI_LIB_DIR/state" ]; do
            if ! kill -0 "$AE3D_CI_LIBRARY_PID" 2>/dev/null; then break; fi
            sleep 1
        done
        if [ ! -s "$AE3D_CI_LIB_DIR/state" ] || ! read -r state rest <"$AE3D_CI_LIB_DIR/state"; then
            echo "libae3d worker exited without publishing state" >"$BUILD_DIR/$target.log"
            echo 1 >"$BUILD_DIR/$target.status"
            return 1
        fi
        if [ "$state" != built ]; then
            route=library-unavailable
        elif [[ "$(<"$AE3D_CI_LIB_DIR/source-only")" == *" $1 "* ]]; then
            route=omitted-export
        fi
    fi
    if [ "$route" = library ]; then
        lib_out="$PWD/build/$target"
        lib_started=$SECONDS
        if (cd "$AE3D_CI_LIB_DIR/$consumer" && ae build --lib "$AE3D_CI_LIB_DIR" "$1" -o "$lib_out") \
               >"$BUILD_DIR/$target.lib.log" 2>&1; then
            cp "$BUILD_DIR/$target.lib.log" "$BUILD_DIR/$target.log"
            echo "built: build/$target against libae3d ($((SECONDS - lib_started)) s)" >>"$BUILD_DIR/$target.log"
            echo 0 >"$BUILD_DIR/$target.status"
            return 0
        fi
        route=library-fallback
        # Why, in one line for the run's log. And a few suites the library
        # cannot serve are built from source, but past FALLBACK_MOST it is
        # the library that is broken for whoever links it: each one from
        # source is the engine compiled again, and six legs of #1783 spent
        # their 54 minutes on that and named no reason.
        why="$(grep -m 1 -iE 'error|undefined|unresolved' "$BUILD_DIR/$target.lib.log" | cut -c1-220)"
        : >"$BUILD_DIR/$target.fell"
        fell="$(find "$BUILD_DIR" -name '*.fell' | wc -l)"
        if [ "$fell" -gt "$FALLBACK_MOST" ]; then
            {
                echo "FAIL not built: $fell suites do not build against libae3d (at most $FALLBACK_MOST are built from source instead)"
                tail -15 "$BUILD_DIR/$target.lib.log"
            } >"$BUILD_DIR/$target.log"
            echo 1 >"$BUILD_DIR/$target.status"
            return 1
        fi
    fi
    AE3D_PROGRAM_CFLAGS="$flags" ./build.sh "$1" "$target" >"$BUILD_DIR/$target.log" 2>&1
    status=$?
    echo "source-route $route $target ${why:-}" >>"$BUILD_DIR/$target.log"
    echo "$status" >"$BUILD_DIR/$target.status"
}

prepare_builds() {
    rm -rf "$BUILD_DIR"
    mkdir -p "$BUILD_DIR"
    # The C half once, up front: every build below would otherwise race to
    # compile the same objects into the same files.
    ./build.sh --natives >"$BUILD_DIR/natives.log" 2>&1 || true
}

build_together() {   # build_together <source> [<source>...]
    prepare_builds
    pool_started=$SECONDS
    in_pool build_one "$@"
    build_costs $((SECONDS - pool_started))
}

# build_costs <wall seconds>: what the pool just spent, from each build's last
# line, so a run's log says where its minutes went rather than only how many
# there were: the sum of each phase over every target, and the slowest three.
build_costs() {
    local logs=("$BUILD_DIR"/*.log)
    [ -f "${logs[0]:-}" ] || return 0
    awk -v wall="$1" -v jobs="$JOBS" '
        /^aetherc: from the cache$/ { cached++ }
        /^built: .* against libae3d \([0-9]+ s\)$/ {
            # The seconds token includes the opening parenthesis, so
            # converting it directly to a number always returned zero.
            seconds = substr($(NF-1), 2) + 0
            lib++; libsecs += seconds
            name = $2; sub(/.*\//, "", name)
            print seconds, name > "/dev/stderr"
        }
        /^built: .*\(aetherc [0-9]+ s, cc [0-9]+ s, link [0-9]+ s\)$/ {
            n++; a += $(NF-7); c += $(NF-4); l += $(NF-1)
            name = $2; sub(/.*\//, "", name)
            total = $(NF-7) + $(NF-4) + $(NF-1)
            print total, name > "/dev/stderr"
            seconds_by_name[name] = total
        }
        /^source-route / {
            routes[$2]++
            route_seconds[$2] += seconds_by_name[$3]
            if ($2 == "library-fallback") {
                name = $3
                why = $0
                sub(/^source-route [^ ]+ [^ ]+ ?/, "", why)
                print "        library fallback: " name (why == "" ? "" : ": " why)
            }
        }
        END {
            if (n) printf "        built %d in %d s, %d at a time: aetherc %d s (%d from its cache), cc %d s, link %d s in all\n", n, wall, jobs, a, cached, c, l
            for (route in routes) printf "        source %-19s %3d programs %5d s in all\n", route, routes[route], route_seconds[route]
            if (lib) printf "        and %d against libae3d, %d s in all\n", lib, libsecs
        }' "${logs[@]}" 2>"$BUILD_DIR/costs"
    if [ -s "$BUILD_DIR/costs" ]; then
        printf '        slowest:'
        sort -rn "$BUILD_DIR/costs" | awk 'NR <= 3 { printf " %s %d s", $2, $1 }'
        printf '\n'
    fi
}

# Read the whole status in Bash for each module, script and suite. A
# missing, empty or malformed status must fail, including on leak shards.
status_ok() {
    [[ -f "$1" && -r "$1" && "$(<"$1")" == 0 ]]
}

built_ok() {   # built_ok <name>
    status_ok "$BUILD_DIR/$1.status"
}

# Most successful builds write only a few lines. Keep the warning gate
# in this shell, avoiding one grep per suite on the macOS leak shards.
build_diagnostics() {   # build_diagnostics <log>
    local line
    [[ -f "$1" && -r "$1" ]] || return 0
    while IFS= read -r line || [[ -n "$line" ]]; do
        case "$line" in *warning*|error*) return 0 ;; esac
    done <"$1" || return 0
    return 1
}

died_on() {   # died_on <status>
    if [ "$1" -gt 128 ] && [ "$1" -lt 160 ]; then
        printf ' (died on signal %d)' "$(($1 - 128))"
    fi
}

# What a failing suite printed: its own FAIL lines and its last lines, the
# engine's notice of the API it fell back to left out. Its first 20 lines
# were printed before, and on macOS the "no Vulkan driver" notice of every
# engine a suite makes filled them, so the log never named the check that
# failed (test_motion_cost on #727).
suite_failure() {   # suite_failure <output>
    local quiet
    quiet="$(printf '%s\n' "$1" | grep -v 'no Vulkan driver')"
    # A frame whose fence never came is why every check of its picture failed.
    printf '%s\n' "$quiet" | grep 'did not signal' | sed 's/^/        /' | head -2
    # Each FAIL line with the lines before it: a suite says what it measured,
    # and on which seed, just above the check that holds it (#1976).
    printf '%s\n' "$quiet" | grep -E -B 12 'FAIL' | sed 's/^/        /' | cut -c1-400 | head -60
    # A crash says why just above its stack, and the stack alone is longer than
    # the last lines: test_knockdowns' was printed from its fourth frame on.
    if printf '%s\n' "$quiet" | grep -q 'native crash, signal'; then
        crash_lines "$quiet"
    else
        printf '%s\n' "$quiet" | sed 's/^/        /' | tail -12
    fi
}

# A crashed program's last words: the lines before it, and its stack.
crash_lines() {   # crash_lines <output>
    printf '%s\n' "$1" | grep -B 6 -A 24 'native crash, signal' | cut -c1-200 | sed 's/^/        /' | head -40
}

# The part of a suite that crashed, alone, for a suite too long to run again
# whole under a checker: its setting for that, or nothing.
crash_env() {   # crash_env <binary>
    case "${1##*/}" in
        test_knockdowns) echo AE3D_KNOCK_BATCH=3 ;;
    esac
}

have_valgrind() {
    command -v valgrind >/dev/null 2>&1 || sudo -n apt-get install -y -q valgrind >/dev/null 2>&1 || true
    command -v valgrind >/dev/null 2>&1
}

# The part of a passing suite read for memory it does not own, on Linux: a
# start, a walk and a stop on a kerb (#1925), and a figure's state laid into a
# second engine (#2022). A read past a block's end or into a freed one passes
# unseen until the memory happens to hold something else: #2022's was found
# only once it had damaged the heap, and #1925's run differs one time in 15.
memory_env() {   # memory_env <suite>
    case "$1" in
        test_feet_edges) echo AE3D_EDGES_ONLY=30 ;;
        test_knockdowns) echo AE3D_KNOCK_BATCH=3 ;;
    esac
}

# That part run under valgrind: 0 where it touched nothing it does not own,
# was not asked, or could not be read (said). What it touched is printed. Only
# that: which bits are undefined is not read, the drivers' own are.
memory_sound() {   # memory_sound <suite>
    [ "$TIER" = suites ] && [ "$ci_host_os" = Linux ] || return 0
    memory_part="$(memory_env "$1")"
    [ -n "$memory_part" ] || return 0
    if ! have_valgrind; then
        echo "        | $1, $memory_part: no valgrind here, its memory not read"
        return 0
    fi
    memory_started=$SECONDS
    memory_says="$(bounded "$RUN_LIMIT" env "$memory_part" valgrind -q --undef-value-errors=no --num-callers=20 --error-exitcode=99 ./build/"$1" 2>&1)"
    memory_status=$?
    echo "        | $1, $memory_part, under valgrind: status $memory_status, $((SECONDS - memory_started)) s"
    # 126 and 127: it never ran. A check of the suite's own that fails here,
    # slowed 30 times, or a run past its limit, is said above and no more.
    case "$memory_status" in 99|126|127) ;; *) return 0 ;; esac
    printf '%s\n' "$memory_says" | grep -E '^==[0-9]+==' | cut -c1-200 | sed 's/^/        /' | head -60
    return 1
}

# An abort inside an allocation is a heap damaged before it, by something else.
# Run again under valgrind, the write that damaged it is named with its stack,
# and the block it hit with the stacks that made and freed it; without valgrind,
# under glibc's checking allocator, which stops as the damaged block is freed.
# Linux only, and only for a program that has aborted.
trace_heap() {   # trace_heap <status> <binary>
    [ "$1" -eq 134 ] && [ "$ci_host_os" = Linux ] || return 0
    heap_part="$(crash_env "$2")"
    if have_valgrind; then
        heap_says="$(env ${heap_part:+"$heap_part"} timeout "$RUN_LIMIT" valgrind -q --undef-value-errors=no --num-callers=20 "$2" 2>&1)"
        echo "        --- run again under valgrind${heap_part:+, $heap_part}: status $? ---"
        printf '%s\n' "$heap_says" | grep -E '^==[0-9]+==' | cut -c1-200 | sed 's/^/        /' | head -90
        return 0
    fi
    heap_says="$(env ${heap_part:+"$heap_part"} LD_PRELOAD=libc_malloc_debug.so.0 GLIBC_TUNABLES=glibc.malloc.check=3 timeout "$RUN_LIMIT" "$2" 2>&1)"
    echo "        --- run again with every block checked as it is freed${heap_part:+, $heap_part}: status $? ---"
    crash_lines "$heap_says"
}

# The lines a suite asks the log to keep, passing or failing: each one
# beginning "ci: ", the measure a check is held to beside its bound. A
# failing suite's own lines are its FAIL lines and its last ones, and a
# passing suite's none, so how near a bound a check sits was never in a
# log: test_backend_parity's "two lights" failed two runs in three on
# llvmpipe with nothing to say by how much (#1101).
suite_notes() {   # suite_notes <output>
    # Most suites have no lines to keep. Avoid starting a pipeline
    # for each of those, including the reports read back under leaks.
    case "$1" in
        "ci: "*|*$'\nci: '*) ;;
        *) return 0 ;;
    esac
    printf '%s\n' "$1" | grep -E '^ci: ' | sed 's/^ci: /        | /'
}

# A crash on a headless runner leaves only "died on signal 11". When the status
# is a signal and gdb is present, run the program again under it and print the
# native stack, so the log names the frame that fell over instead of a core
# file nobody can open. Off unless AE3D_CI_TRACE is set, since it re-runs a
# crashing program.
trace_crash() {   # trace_crash <status> <binary> [args...]
    [ -n "${AE3D_CI_TRACE:-}" ] || return 0
    trace_status="$1"; shift
    [ "$trace_status" -gt 128 ] && [ "$trace_status" -lt 160 ] || return 0
    command -v gdb >/dev/null 2>&1 || return 0
    echo "        --- native stack (gdb) ---"
    AE3D_FRAMES="${FRAMES:-3}" gdb -batch -nx \
        -ex run -ex bt -ex quit --args "$@" 2>&1 \
        | grep -E '^#[0-9]+|Program received|signal SIG' | sed 's/^/        /' | head -25
}

. "$PWD/scripts/native.sh"

# A PNG's size, without a decoder: the IHDR width and height are two big-endian
# 32-bit words at a fixed offset, after the signature and the chunk header.
# od's -j, -N and -t x1 are POSIX, so this reads the same on macOS; the
# words are put together by hand since --endian is GNU-only.
snapshot_size() {
    set -- $(od -An -t x1 -j 16 -N 8 "$1" 2>/dev/null)
    [ $# -eq 8 ] || return 0
    echo "$((0x$1$2$3$4))x$((0x$5$6$7$8))"
}

snapshot_is() {
    [ -n "$2" ] || return 0
    [ "$(snapshot_size "$1")" = "$2" ]
}

step "platform link libraries"
# Every host this can be built on, checked from any host. Windows had no arm
# at all and the catch-all's -lm cannot link an OpenGL program, so ae3d could
# not be linked there however complete the install was (#80). A missing arm is
# invisible from the machine that does not need it, which is why this runs
# everywhere rather than only where it applies.
. "$ROOT/scripts/platform.sh"
check_platform() {   # check_platform <uname> <library that must be there>
    libs="$(ae3d_platform_libs "$1")"
    case "$libs" in
        *"$2"*) pass "uname=$1 links $2" ;;
        *)      fail "uname=$1 does not link $2 (got: $libs)" ;;
    esac
}
check_platform Darwin            "-framework OpenGL"
check_platform Linux             "-ldl"
check_platform MINGW64_NT-10.0   "-lopengl32"
check_platform MINGW64_NT-10.0   "-lgdi32"
check_platform MSYS_NT-10.0      "-lopengl32"
check_platform Windows_NT        "-lopengl32"

step "a program's generated C, read as ae build reads it"
# The include directories the generated C names, as -I flags (aether#1986):
# not read, a header named from its module's directory was found only where
# a -I happened to point there. Windows paths and line ends included.
directives="$(mktemp -t ae3d_directives.XXXXXX)"
printf '// aether-include: C:\\aether\\contrib\\vulkan\\vk\r\n// aether-include: /opt/aether/std/intarr\n#include "x.h"\n' > "$directives"
includes="$(ae3d_program_includes "$directives")"
if [ "$includes" = " -IC:/aether/contrib/vulkan/vk -I/opt/aether/std/intarr" ]; then
    pass "each // aether-include: is a -I"
else
    fail "each // aether-include: is a -I (got: '$includes')"
fi
rm -f "$directives"
# The runtime DLL is current only when built from the archive its stamp
# names: a newer-than test kept a newer toolchain's runtime for an older one,
# and an archive dated ahead of the clock had every build rebuild it at once
# (#692).
runtime="$(mktemp -t ae3d_runtime.XXXXXX)"
printf '%s\n' "/a/libaether.a 10 20" > "$runtime.stamp"
if ae3d_runtime_current "$runtime" "/a/libaether.a 10 20" &&
   ! ae3d_runtime_current "$runtime" "/b/libaether.a 10 20" &&
   ! ae3d_runtime_current "$runtime" "/a/libaether.a 11 20"; then
    pass "the runtime DLL is current only for the archive it was built from"
else
    fail "the runtime DLL is current only for the archive it was built from"
fi
rm -f "$runtime.stamp"
if ae3d_runtime_current "$runtime" "/a/libaether.a 10 20"; then
    fail "a runtime DLL with no stamp is rebuilt"
else
    pass "a runtime DLL with no stamp is rebuilt"
fi
rm -f "$runtime"

step "the agent channel stays behind its gate"
# The one property the channel's whole design rests on, and the one thing a
# timing test cannot check: an ungated hook is a change to the source, not a
# state at run time. See scripts/check_agent_gating.sh.
./scripts/check_agent_gating.sh 2>/tmp/ae3d_gate.log
gate_status=$?
if [ "$gate_status" -eq 0 ]; then
    pass "engine.loop reaches the agent only through e.agent_on"
elif [ "$gate_status" -eq 1 ]; then
    fail "engine.loop reaches the agent outside the gate"
    sed "s/^/        /" /tmp/ae3d_gate.log | head -10
else
    # 126 is "not executable", 127 is "not found". Reporting either as an
    # ungated hook names a bug that is not there and hides the one that is.
    fail "check_agent_gating.sh could not run (exit $gate_status)"
    sed "s/^/        /" /tmp/ae3d_gate.log | head -5
fi

step "exported fixtures match the exporter"
# Catches an exporter change that nobody regenerated the fixtures for. The
# committed assets under tests/fixtures/exported/ are what test_assets runs
# against on machines with no Blender, so they have to be what this exporter
# actually produces rather than what it produced once.
#
# Skips where Blender is absent, which is most CI.
if command -v blender >/dev/null 2>&1 || [ -n "${BLENDER:-}" ]; then
    check_exported() {   # check_exported <blend> <committed directory>
        fresh="$(mktemp -d)"
        ./scripts/export_assets.sh "$1" "$fresh" >/tmp/ae3d_export.log 2>&1
        if [ ! -f "$fresh/manifest.json" ]; then
            skip "$2" "the exporter produced nothing (see /tmp/ae3d_export.log)"
        # A figure's impostor (impostor_<figure>*) is baked from the exported
        # scene by tools/bake_impostor.ae, not written by the exporter; the
        # scenes' bake step checks it.
        elif diff -r -x 'impostor_*' "$2" "$fresh" >/tmp/ae3d_export_diff.log 2>&1; then
            pass "$2 is what the exporter produces"
        else
            fail "$2 is stale; run ./scripts/export_assets.sh"
            sed 's/^/        /' /tmp/ae3d_export_diff.log | head -10
        fi
        rm -rf "$fresh"
    }
    check_exported tests/fixtures/spin.blend tests/fixtures/exported
    check_exported resources/blender/showcase.blend resources/blender/showcase
    check_exported resources/blender/zombie_street.blend resources/blender/zombie_street
    check_exported resources/blender/car.blend resources/blender/car
    check_exported tests/fixtures/lights.blend tests/fixtures/exported_lights
else
    skip "exported fixtures" "no Blender"
fi

if in_tier suites && first_shard; then
step "no two surfaces share a plane"
# Z-fighting is two faces in one plane close enough in depth that rounding
# decides which is in front. Looked for on screen it depends on where the
# camera happens to be; looked for in the geometry, either two faces share a
# plane and overlap or they do not. Runs against the committed export, so it
# needs no Blender.
if ! ./build.sh tools/check_coplanar.ae >/tmp/ae3d_coplanar.log 2>&1; then
    fail "check_coplanar (build)"
    sed 's/^/        /' /tmp/ae3d_coplanar.log | head -12
else
    for exported in resources/blender/zombie_street resources/blender/showcase resources/blender/car; do
        if ./build/check_coplanar "$exported" >/tmp/ae3d_coplanar.log 2>&1; then
            pass "$exported has no coplanar overlaps"
        else
            fail "$exported has surfaces that would fight over the same depth"
            sed 's/^/        /' /tmp/ae3d_coplanar.log | head -12
        fi
    done
fi

step "every window pane faces the street"
# A pane is one sheet drawn from its front: one wound into its building is
# culled from the street, and the window is a hole onto the hollow shell
# behind it (#478). Read back from the committed export, so no Blender.
if ! ./build.sh tools/check_panes.ae >/tmp/ae3d_panes.log 2>&1; then
    fail "check_panes (build)"
    sed 's/^/        /' /tmp/ae3d_panes.log | head -12
elif ./build/check_panes resources/blender/zombie_street >/tmp/ae3d_panes.log 2>&1; then
    pass "resources/blender/zombie_street's panes all face out"
else
    fail "resources/blender/zombie_street has panes facing into their buildings"
    sed 's/^/        /' /tmp/ae3d_panes.log | head -12
fi

step "docs/agent.md matches the engine's command table"
# A doc written by hand beside a protocol is a doc that describes last month's
# protocol. This one is generated from the same table `help` answers with, so
# the check is that it was regenerated after the table changed.
./scripts/gen_agent_docs.sh --check >/tmp/ae3d_docs.log 2>&1
docs_status=$?
if [ "$docs_status" -eq 0 ]; then
    pass "docs/agent.md is what the schema produces"
elif [ "$docs_status" -ne 1 ]; then
    # Anything but 1 is "could not check": 2 from the script itself, 126 when
    # it is not executable, 127 when it is not there. Only 1 means the page
    # and the schema actually disagree.
    skip "docs/agent.md" "$(head -1 /tmp/ae3d_docs.log)"
else
    fail "docs/agent.md is out of date; run ./scripts/gen_agent_docs.sh"
    sed "s/^/        /" /tmp/ae3d_docs.log | head -12
fi

step "docs/motion's code is its examples' code"
# Every code block in docs/motion is a region of a program under
# examples/docs, which the examples' step builds and runs (#1027): a block
# with no program behind it, or one that drifted from its program, fails.
./scripts/check_doc_examples.sh >/tmp/ae3d_doc_examples.log 2>&1
doc_examples_status=$?
if [ "$doc_examples_status" -eq 0 ]; then
    pass "$(tail -1 /tmp/ae3d_doc_examples.log)"
elif [ "$doc_examples_status" -ne 1 ]; then
    skip "docs/motion's code" "$(head -1 /tmp/ae3d_doc_examples.log)"
else
    fail "docs/motion's code differs from examples/docs"
    sed "s/^/        /" /tmp/ae3d_doc_examples.log | head -24
fi

# The Vulkan shaders are generated from the GLSL in src/ae3d/shaders, and
# from the trees of the shaders written with `quote` (ae3d.shaders.fxaa), and
# checked in. An edit to the GLSL without the generator run after it leaves
# Vulkan on the previous shader, which fails parity in ways that look like
# real bugs; the check is that the checked-in files are what the source makes,
# that each quoted shader's SPIR-V was made from a tree of its hash, and that
# every shader's SPIR-V is, byte for byte, what glslang makes of it. It
# needs glslang 16.6.0, the version the SPIR-V is made with, and says so when
# it is not on PATH (scripts/glslang.sh fetches Khronos' build on Linux).
# On Linux x86_64 that glslang is fetched (and kept) here as the CI workflow
# does, so a lab machine with its distro's older glslang checks the shaders
# too, rather than reporting them out of date. Elsewhere, PATH's is used.
shaders_path="$PATH"
if [ "$(uname -s)-$(uname -m)" = "Linux-x86_64" ]; then
    if glslang_bin=$(./scripts/glslang.sh 2>/tmp/ae3d_glslang.log); then
        shaders_path="$glslang_bin:$PATH"
    fi
fi
step "Vulkan shaders regenerated"
if ! ./build.sh tools/generate_shaders.ae >/tmp/ae3d_shaders.log 2>&1; then
    fail "generate_shaders (build)"
    sed "s/^/        /" /tmp/ae3d_shaders.log | head -12
elif PATH="$shaders_path" ./build/generate_shaders --check >/tmp/ae3d_shaders.log 2>&1; then
    pass "src/ae3d/vkspirv/glsl, vkscene, vkspirv's SPIR-V and src/ae3d/metal are what src/ae3d/shaders and the quoted shaders produce"
else
    fail "generated Vulkan shaders are out of date; run build/generate_shaders"
    sed "s/^/        /" /tmp/ae3d_shaders.log | head -12
    # The right files, for whoever cannot make them (scripts/fresh_shaders.sh):
    # CI keeps this directory with the job.
    if [ -n "${AE3D_PARITY_DUMP_FAILED:-}" ]; then
        PATH="$shaders_path" ./scripts/fresh_shaders.sh "$AE3D_PARITY_DUMP_FAILED" 2>&1 | sed "s/^/        /"
    fi
fi

# The same trees' MSL (src/ae3d/metal), which the generator checks is
# current beside the GLSL, compiled by Metal's own compiler with every
# warning an error; each struct of a uniform block carries static_asserts of
# its std140 offsets, so this holds the MSL's layout to the block's too.
if [ "$(uname -s)" = "Darwin" ]; then
    step "Metal shaders compile"
    ./scripts/msl_check.sh >/tmp/ae3d_msl.log 2>&1
    msl_status=$?
    if [ "$msl_status" -eq 0 ]; then
        pass "$(tail -1 /tmp/ae3d_msl.log | sed 's/^msl_check: //')"
    elif [ "$msl_status" -eq 2 ]; then
        skip "src/ae3d/metal" "$(tail -1 /tmp/ae3d_msl.log)"
    else
        fail "src/ae3d/metal does not compile clean"
        sed "s/^/        /" /tmp/ae3d_msl.log | head -20
    fi
fi

fi

step "native layer, warnings as errors"
# Same compiler search as build.sh: a Windows toolchain need not ship `cc`.
if [ -z "${CC:-}" ]; then
    for candidate in cc gcc clang; do
        if command -v "$candidate" >/dev/null 2>&1; then CC="$candidate"; break; fi
    done
fi
CC="${CC:-cc}"
# The flags build.sh and the editor's build use, from the same functions: a
# probe of its own here found GLFW only through pkg-config and Vulkan never
# through the SDK, so the native step could fail on a machine every other
# step built on (#408).
. "$ROOT/scripts/native.sh"
ae3d_glfw_flags
ae3d_vulkan_flags
for src in native/*/*.c; do
    if "$CC" -c -O2 $(ae3d_fp_flags) -Wall -Wextra -Werror $GLFW_CFLAGS $VULKAN_CFLAGS "$src" -o /dev/null 2>/tmp/ae3d_cc.log; then
        pass "$src"
    else
        fail "$src"
        sed 's/^/        /' /tmp/ae3d_cc.log | head -20
    fi
done
if [ "$(uname -s)" = "Darwin" ]; then
    if "$CC" -c -O2 $(ae3d_fp_flags) -Wall -Wextra -Werror -fobjc-arc $GLFW_CFLAGS native/platform/metal_surface.m -o /dev/null 2>/tmp/ae3d_cc.log; then
        pass "native/platform/metal_surface.m"
    else
        fail "native/platform/metal_surface.m"
        sed 's/^/        /' /tmp/ae3d_cc.log | head -20
    fi
fi

# A program that draws in a toolkit's window, or in none, links no GLFW.
if in_tier suites && first_shard; then
    if ./scripts/check_alone.sh >/tmp/ae3d_alone.log 2>&1; then
        pass "ae3d.glpass, ae3d.vkpass and ae3d.mtlpass link without GLFW"
    else
        fail "ae3d.glpass, ae3d.vkpass and ae3d.mtlpass link without GLFW"
        sed 's/^/        /' /tmp/ae3d_alone.log | tail -20
    fi
fi

# The motion modules retired onto the pipeline (#860, docs/animation-
# pipeline.md, "The old modules: frozen") stay gone: nothing in the engine,
# its tests, tools, examples or editor imports one again.
if in_tier suites && first_shard; then
step "retired motion modules stay retired"
if git grep -nE '^import ae3d\.(idle|lookat|feet|locomotion)\b' -- src tests tools examples editor scripts benchmarks >/tmp/ae3d_retired.log 2>/dev/null; then
    fail "an import of a retired motion module"
    sed 's/^/        /' /tmp/ae3d_retired.log | head -10
else
    pass "no import of ae3d.idle, ae3d.lookat, ae3d.feet or ae3d.locomotion"
fi
fi

# One runner is enough to say a module stopped compiling: the check is the
# compiler's front end, the same on every platform, and each platform's
# suites compile the modules they import again. On macOS it was two of the
# critical path's thirteen minutes.
if in_tier suites && first_shard; then
step "modules type-check"
# In the pool, JOBS at a time, and said in order after: one after another
# they were most of the first Linux suites shard (19 to 25 minutes of its
# 40, run 41249856048 cut off in its last step).
export CHECK_DIR="${TMPDIR:-/tmp}/ae3d_checks"
rm -rf "$CHECK_DIR"
mkdir -p "$CHECK_DIR"
check_module() {   # check_module <module>: a program importing it through aetherc, its log and status under CHECK_DIR
    probe="$(mktemp -t ae3d_probe.XXXXXX).ae"
    printf 'import %s\nmain() { println("ok") }\n' "$1" > "$probe"
    # The same search path build.sh gives every program: the engine, and
    # the physics engine in its submodule, which ae3d.physics imports.
    # The examples' shared code is found from the root (where aetherc runs),
    # as they import it, with the same path: examples/lib/street, which
    # builds the street's colliders, imports ae3d.physics, and with the
    # engine's src alone aephysics was not found.
    lib="$PWD/src:$PWD/deps/aephysics:$PWD/deps/ae2d"
    AETHER_LIB_DIR="$lib" aetherc "$probe" "${probe%.ae}.c" >"$CHECK_DIR/$1.log" 2>&1
    echo $? >"$CHECK_DIR/$1.status"
    rm -f "$probe" "${probe%.ae}.c"
}
checked=""
# A module's own modules too (ae3d.shaders.fxaa, src/ae3d/shaders/fxaa).
# Not ae3dui.panel: it imports aether-ui, which this runner has not got, and
# the editor's builds it, in examples/ui/shader_panel.ae.
for module in src/ae3d/*/ src/ae3d/*/*/; do
    [ -f "$module/module.ae" ] || continue
    name="${module#src/ae3d/}"
    name="${name%/}"
    checked="$checked ae3d.${name//\//.}"
done
# Shared code belonging to the examples, outside the engine's namespace and
# imported by its path from the root (examples.lib.<name>), as the examples
# import it. Type-checked the same way: a module that stops compiling
# should fail here, rather than three lines later in whichever example happens to
# get built first.
for module in examples/lib/*/; do
    [ -e "$module" ] || continue
    name=${module%/}
    checked="$checked examples.lib.${name##*/}"
done
in_pool check_module $checked
for name in $checked; do
    shown="$name"
    case "$name" in examples.lib.*) shown="examples/lib/${name#examples.lib.}" ;; esac
    if status_ok "$CHECK_DIR/$name.status"; then
        pass "$shown"
    else
        fail "$shown"
        sed 's/^/        /' "$CHECK_DIR/$name.log" 2>/dev/null | head -10
    fi
done
fi

# The scripts an object can be given. They are built before the suites because
# a script is a separate library the test opens at runtime rather than
# something linked into it, which is the whole point of one.
step "scripts"
# With them, the fixtures test_script holds the loader to (a library built
# before scripts said their layout, and one built against another engine).
# Built JOBS at a time, each into a log of its own, and judged in order
# after: one at a time they took 58 s of every macOS runner (run
# 50730815301). The first is built alone, as it builds the engine's
# native library if there is none yet, which the rest link against.
script_logs="$(mktemp -d)" || exit 1
script_pids=""
script_running=0
script_first=1
for script_source in resources/scripts/*.ae tests/fixtures/scripts/*.ae; do
    [ -e "$script_source" ] || continue
    script_name=${script_source##*/}
    script_name=${script_name%.ae}
    if [ "$script_first" = 1 ]; then
        ./scripts/build_script.sh "$script_source" >"$script_logs/$script_name.log" 2>&1
        echo $? >"$script_logs/$script_name.rc"
        script_first=0
        continue
    fi
    if [ "$script_running" -ge "$JOBS" ]; then
        wait "${script_pids%% *}"
        case "$script_pids" in *" "*) script_pids="${script_pids#* }" ;; *) script_pids="" ;; esac
        script_running=$((script_running - 1))
    fi
    ( ./scripts/build_script.sh "$script_source" >"$script_logs/$script_name.log" 2>&1; echo $? >"$script_logs/$script_name.rc" ) &
    script_pids="${script_pids:+$script_pids }$!"
    script_running=$((script_running + 1))
done
for script_pid in $script_pids; do wait "$script_pid"; done
script_suffix="$(ae3d_native_suffix)"
for script_source in resources/scripts/*.ae tests/fixtures/scripts/*.ae; do
    [ -e "$script_source" ] || continue
    script_name=${script_source##*/}
    script_name=${script_name%.ae}
    if ! status_ok "$script_logs/$script_name.rc"; then
        fail "script $script_name"
        sed 's/^/        /' "$script_logs/$script_name.log" | head -10
        continue
    fi
    # A script reaches into the engine the host is running, never a copy of its
    # own: two copies of the GL loader means a script drawing through function
    # pointers nothing ever filled in. It links the same library the host does,
    # and this is where that is checked rather than trusted.
    script_lib="build/scripts/$script_name$script_suffix"
    case "$ci_host_os" in
        MINGW*|MSYS*|CYGWIN*|Windows_NT)
            # nm alone cannot answer it here. Linking against an import library
            # leaves a thunk in .text under the imported name, and a DLL that
            # exports nothing explicitly exports those too, so every imported
            # call reads as a definition. So: a script that imports the engine
            # library gets its C from there; one that does not must have none
            # of the engine's C in it at all. (A script that calls only what is
            # Aether now -- the mesh and instance stores, since #398 -- needs no
            # native call and imports no engine library, which is fine.)
            if command -v objdump >/dev/null 2>&1 && command -v nm >/dev/null 2>&1 && [ -f "$script_lib" ]; then
                if ! objdump -p "$script_lib" 2>/dev/null | grep -q "libae3d_native.dll"; then
                    own="$(nm -g "$script_lib" 2>/dev/null | grep -c ' T _\{0,1\}ae3d_' || true)"
                    if [ "${own:-0}" -ne 0 ]; then
                        fail "script $script_name (carries its own copy of $own engine calls)"
                        continue
                    fi
                fi
            fi
            ;;
        *)
            # Where there are no thunks, the sharper question: it defines none
            # of the engine's C itself.
            if command -v nm >/dev/null 2>&1 && [ -f "$script_lib" ]; then
                own="$(nm -g "$script_lib" 2>/dev/null | grep -c ' T _\{0,1\}ae3d_' || true)"
                if [ "${own:-0}" -ne 0 ]; then
                    fail "script $script_name (carries its own copy of $own engine calls)"
                    continue
                fi
            fi
            ;;
    esac
    pass "script $script_name"
done
rm -rf "$script_logs"

# The engine once, as one library its suites link (Aether 0.981's package
# libraries, whose structs are named by module so two of a name can share
# one), where build.sh compiles it into every suite again: about 92 of its
# 160 modules a suite, 14 to 32 s each on macOS, against a second or so
# linking. The library builds in about a minute. On Linux and macOS; the
# Windows leg builds every suite from source as before, and so does a run
# with AE3D_CI_LIB=0. A library that will not build is said, and the suites
# build from source: slower, not wrong.
#
# What the library cannot carry yet -- a function that returns a tuple or
# takes a slice or a distinct type -- is left out of what a suite sees, so a
# suite that calls one does not build against it and falls back (build_one).
# The consumer directory has the tests and examples a suite imports by path
# but not src/, which would otherwise come first and compile the engine in.
#
# It builds in the background, beside the suites that cannot use it (build_one
# takes those first): one aetherc and one cc over the whole engine, 297 s on a
# four-core Linux runner, where the cores built nothing else while it did.
# `state` in its directory says how it went once it has: `built <s> <left
# out>` or `failed <s>`.

engine_library_start() {
    AE3D_CI_LIB_DIR=""
    [ "${AE3D_CI_LIB:-1}" = 1 ] || return 0
    case "$ci_host_os" in
        Linux)  lib_ext=so ;;
        Darwin) lib_ext=dylib ;;
        *)      return 0 ;;
    esac
    AE3D_CI_LIB_DIR="${TMPDIR:-/tmp}/ae3d_lib"
    rm -rf "$AE3D_CI_LIB_DIR"
    mkdir -p "$AE3D_CI_LIB_DIR/consumer"
    engine_library "$AE3D_CI_LIB_DIR" "$lib_ext" &
    lib_pid=$!
    export AE3D_CI_LIBRARY_PID="$lib_pid"
}

# The programs given, each by how it is built (suite_routes.awk), for
# build_one: AE3D_CI_ROUTES. Those on the library in against_lib, the rest in
# source_only, which are built while the library is.
classify_builds() {   # classify_builds <source>...
    routes="$(awk -v host="$ci_host_os" -v compiler_ref="${AETHER_REF:-}" -f scripts/suite_routes.awk "$@")" || return 1
    source_only=""
    against_lib=""
    AE3D_CI_ROUTES=" "
    while read -r s route optimise; do
        [ -n "$s" ] || continue
        AE3D_CI_ROUTES="$AE3D_CI_ROUTES$s=$route,$optimise "
        # Record benchmark routes now, but leave them out of the test pool.
        case "$s" in benchmarks/*) continue ;; esac
        if [ "$route" = library ]; then
            against_lib="$against_lib $s"
        else
            source_only="$source_only $s"
        fi
    done <<< "$routes"
    export AE3D_CI_ROUTES
}

engine_library_said() {   # after the suites' builds: how the library went
    [ -n "${AE3D_CI_LIB_DIR:-}" ] || return 0
    wait "$lib_pid" 2>/dev/null || true
    if ! read -r lib_how lib_secs lib_left lib_from <"$AE3D_CI_LIB_DIR/state"; then
        fail "libae3d build produced no state"
        return
    fi
    if [ "$lib_how" = built ] && [ "$lib_from" = cached ]; then
        echo "        libae3d from the compile cache (nothing it is built from changed), $lib_left of its functions left out of it"
    elif [ "$lib_how" = built ]; then
        echo "        libae3d built in $lib_secs s beside them, $lib_left of its functions left out of it"
    else
        echo "        libae3d did not build ($lib_secs s); every suite built from source:"
        awk '/^error|error:/ && ++n <= 5 { print "          " $0 }' "$AE3D_CI_LIB_DIR/build.log"
        # Keep all suite diagnostics, but never mark an unexpected
        # source-only run green on the hosted library tiers.
        if [ "${GITHUB_ACTIONS:-}" = true ]; then fail "libae3d build"; fi
    fi
}

engine_library() {   # engine_library <dir> <ext>
    lib_dir="$1"
    lib_started=$SECONDS
    if ! engine_library_package "$lib_dir" "libae3d.$2"; then
        echo "failed $((SECONDS - lib_started))" >"$lib_dir/state.part"
        mv "$lib_dir/state.part" "$lib_dir/state"
        return 0
    fi
    # The catalog can omit individual exports. Classify direct calls
    # once before publishing state, for both fresh and restored packages.
    awk -f scripts/library_exclusions.awk "$lib_dir/build.log" $lib_users >"$lib_dir/source-only" ||
        : >"$lib_dir/source-only"
    # Parallel workers must never rewrite a shared consumer manifest.
    mkdir -p "$lib_dir/consumer-opt"
    for dir in consumer consumer-opt; do
        ln -s "$ROOT/tests" "$lib_dir/$dir/tests"
        ln -s "$ROOT/examples" "$lib_dir/$dir/examples"
        ln -s "$ROOT/tools" "$lib_dir/$dir/tools"
        if [ -n "$smoke_targets" ]; then ln -s "$ROOT/benchmarks" "$lib_dir/$dir/benchmarks"; fi
    done
    # -O0 as build.sh compiles a suite's own C (SUITE_CFLAGS); the engine in
    # the library is optimised. At ae build's -O2, GCC's range analysis read
    # test_engine_voice's sample buffers as possibly 2^64 bytes long
    # (-Walloc-size-larger-than), and a warning fails a suite here.
    for dir in consumer consumer-opt; do
        level=-O0
        if [ "$dir" = consumer-opt ]; then level=-O2; fi
        cat >"$lib_dir/$dir/aether.toml" <<EOF
[package]
name = "ae3d-suites"

[build]
cflags = "-ffp-contract=off $level"
EOF
    done
    echo "built $((SECONDS - lib_started)) $(grep -cE 'stub skipped|skipping alias stub' "$lib_dir/build.log") $lib_from" \
        >"$lib_dir/state.part"
    mv "$lib_dir/state.part" "$lib_dir/state"
}

if in_tier suites leaks platform; then
# A suite run on `backends` (vulkan, opengl or both: platform.backend_on)
# and judged: passed, skipped for want of what it needs, or failed.
run_suite() {   # run_suite <name> <backends>
    run_started=$SECONDS
    # The normal run already computes the cross-platform hashes. Keep
    # incomplete output private until the suite has passed.
    local trail=""
    if [ -n "${AE3D_CI_TRAIL_DIR:-}" ]; then
        case "$1" in
            test_determinism)
                trail="$AE3D_CI_TRAIL_DIR/physics"
                local -x AE3D_DETERMINISM_TRAIL="$trail.part" ;;
            test_net_anim)
                trail="$AE3D_CI_TRAIL_DIR/anim"
                local -x AE3D_ANIM_TRAIL="$trail.part" ;;
        esac
    fi
    output="$(AE3D_BACKENDS="$2" AE3D_FRAMES="$FRAMES" bounded "$RUN_LIMIT" ./build/"$1" 2>&1)"
    suite_status=$?
    # What each run cost, for the slowest said after the suites (#1209): the
    # build's costs are said with the builds, and the runs' were nowhere.
    echo "$((SECONDS - run_started)) $1" >>"$BUILD_DIR/runs"
    if [ "${reporting:-0}" = 1 ] && [ "$2" = both ] && [ "$suite_status" -ne 0 ] && ! gl_alone "$output"; then reporting=0; fi
    if [ "$suite_status" -eq 124 ]; then
        fail "$1 (still running after ${RUN_LIMIT}s)"
        printf '%s\n' "$output" | sed 's/^/        /' | tail -10
    elif [ "$suite_status" -ne 0 ]; then
        fail "$1$(died_on "$suite_status")"
        suite_failure "$output"
        [ "$reporting" = 1 ] || { trace_heap "$suite_status" ./build/"$1"; trace_crash "$suite_status" ./build/"$1"; }
    elif [[ "$output" == *"all checks passed"* ]]; then
        if [ -n "$trail" ] && [ -s "$trail.part" ] &&
           [[ "$output" != *"could not write the trail"* ]]; then
            mv "$trail.part" "$trail" || echo "        trail unavailable for $1, will regenerate"
        fi
        if memory_sound "$1"; then pass "$1"; else fail "$1 (touches memory it does not own)"; fi
    elif [[ "$output" == *SKIP* && "$output" != *FAIL* ]]; then
        # A suite that cannot run where it finds itself, for want of a display,
        # a GPU or a driver, is not a suite that failed.
        skip "$1" "$(printf '%s' "$output" | grep -m1 "SKIP" | sed 's/.*SKIP *//')"
    else
        fail "$1"
        suite_failure "$output"
    fi
}

step "test suites"
SUITES="$(suite_sources)"
# The Linux suites tier runs short benchmark probes after its tests.
# Keep the same compiled engine for these probes. Their own C gets -O2.
smoke_targets=""
if [ "$TIER" = suites ] && [ -n "${CI:-}" ]; then smoke_targets="$(benchmark_sources)"; fi
lib_users="$SUITES $smoke_targets"
engine_library_start
smoke_library="$AE3D_CI_LIB_DIR"
export AE3D_CI_LIB_DIR
SUITES_BUILT="$SUITES"
if [ -n "${AE3D_CI_LIB_DIR:-}" ]; then
    # One classification for scheduling, worker flags and the cost report.
    # Keep both partitions stable. Execution still follows SUITES.
    classify_builds $SUITES $smoke_targets || fail "classifying suites"
    SUITES_BUILT="$source_only $against_lib"
fi
if [ "${AE3D_CI_GPU:-1}" = 0 ]; then
    # The Mac leak shards hash each path independently. Count skipped
    # graphics suites without hashing every CPU suite a second time.
    # Round-robin shards still need every path to preserve the rotation.
    if [ "$TIER" = leaks ]; then
        drawn="$(suite_sources drawn | wc -l)"
    else
        drawn="$(AE3D_CI_GPU=1 suite_sources | wc -l)"
        drawn=$((drawn - $(printf '%s\n' $SUITES | wc -l)))
    fi
    [ "$drawn" -gt 0 ] && skip "$drawn suites that draw" "AE3D_CI_GPU=0: no window, GL context or Vulkan device here"
fi
. scripts/leak_workers.sh
leak_dir=""
if [ -z "${AE3D_SKIP_LEAKS:-}" ] && command -v leaks >/dev/null 2>&1 && in_tier leaks; then
    # Vulkan's heap where OpenGL reports (#1129): an OpenGL-only leak no
    # longer gates, as an OpenGL-only failure does not.
    LEAK_BACKENDS=both
    [ "$CI_GL" = report ] && LEAK_BACKENDS=vulkan
    leak_dir="$(mktemp -d)" || exit 1
    export leak_dir RUN_LIMIT LEAK_BACKENDS FRAMES
    export -f bounded
fi
# The suites' own C unoptimised: the one file a change to the engine makes
# anew for every suite, the bulk of its compile, and none of its running
# time but for the few marked `// ci: optimised` (#511). test_motion's
# compiles in 4 s for 16, and runs in the same 5.4 s.
export SUITE_CFLAGS=-O0
run_built_suite() {
    suite="$1"
    name=${suite##*/}
    name=${name%.ae}
    if ! built_ok "$name"; then
        fail "$name (build)"
        sed 's/^/        /' "$BUILD_DIR/$name.log" | head -20
        return
    fi
    if build_diagnostics "$BUILD_DIR/$name.log"; then
        fail "$name (build warnings or errors)"
        grep -E "warning|^error|In function|inlined from" "$BUILD_DIR/$name.log" | sed 's/^/        /' | head -30
        return
    fi
    if ! have_display && grep -q "ae3d.engine" "$suite"; then
        skip "$name" "no display"
        return
    fi
    # Most leak candidates need only the scan. Check once before
    # considering a separate, timed run for the rest.
    if one_run "$suite"; then
        scan_once "$name"
        return
    fi
    if wait_for_quiet "$suite"; then return; fi
    [ -n "$quiet" ] || start_early_leak "$name"
    if [ "$CI_GL" = report ] && touches_gl "$suite"; then
        run_suite "$name" vulkan
        reporting=1
        run_suite "$name" "$(gl_backends_for "$name")"
        reporting=0
    else
        run_suite "$name" both
    fi
    suite_notes "$output"
}
. scripts/run_built_suites.sh
if [ -s "$BUILD_DIR/runs" ]; then
    # Keep the original order for the report. Count and sum during the
    # sorted scan, including on each macOS leak shard.
    suite_times="$(<"$BUILD_DIR/runs")"
    sort -rn "$BUILD_DIR/runs" | awk '
        { seconds += $1 }
        NR <= 3 { slow = slow sprintf(" %s %d s", $2, $1) }
        END { printf "        ran %d in %d s; slowest:%s\n", NR, seconds, slow }
    '
fi

fi

if in_tier suites; then
step "Vulkan under the validation layer, synchronization included"
. scripts/validation_layer.sh
# The suites that read frames back, run again with the Khronos layer and its
# synchronization validation on: a frame copied out while the pass that wrote
# it was still writing, or overwritten while the copy was still reading it,
# or a draw through a descriptor naming a destroyed image, renders right on
# almost every device and run, and only the layer says so (#458). Any error
# the layer reports fails the suite. The loader names every layer it inserts
# when asked (VK_LOADER_DEBUG=layer): a run it did not insert the layer into
# would pass having checked nothing, so that is a skip, never a pass.
for name in $(validation_targets "$SUITES"); do
    reporting=0
    if ! built_ok "$name"; then
        skip "$name under the layer" "did not build"
        continue
    fi
    if ! have_display; then
        skip "$name under the layer" "no display"
        continue
    fi
    # Under the layer is Vulkan's check: Vulkan alone where OpenGL reports,
    # the parity suite (which needs both) reporting with OpenGL.
    layer_backends=both
    if [ "$CI_GL" = report ] && [ -f "tests/$name.ae" ] && touches_gl "tests/$name.ae"; then
        layer_backends=vulkan
        [ "$name" = test_backend_parity ] && { layer_backends=both; reporting=1; }
    fi
    # (Exported in the command's own subshell: a variable's words are no
    # assignments where a command begins.)
    output="$(export $SYNC_VALIDATION
              AE3D_BACKENDS="$layer_backends" VK_LOADER_DEBUG=layer AE3D_VK_VALIDATION=1 \
              AE3D_FRAMES="$FRAMES" bounded "$RUN_LIMIT" ./build/"$name" 2>&1)"
    layered_status=$?
    if [ "$layered_status" -eq 0 ] && ! grep -F 'Insert instance layer "VK_LAYER_KHRONOS_validation"' <<< "$output" >/dev/null; then
        skip "$name under the layer" "the Khronos validation layer is not installed"
        continue
    fi
    diagnostics="$(validation_messages <<< "$output")"
    # What the layer says is Vulkan's, and so is a check not named OpenGL's.
    if [ -n "$diagnostics" ] || { [ "$layered_status" -ne 0 ] && ! gl_alone "$output"; }; then reporting=0; fi
    if [ "$layered_status" -ne 0 ]; then
        fail "$name under the layer$(died_on "$layered_status")"
        printf '%s\n' "$output" | grep -v '^\[Vulkan Loader\]' | sed 's/^/        /' | tail -10
    elif [ -n "$diagnostics" ]; then
        fail "$name under the layer (validation warnings or errors)"
        sed -n '1,10s/^/        /p' <<< "$diagnostics"
    elif printf '%s' "$output" | grep -q "all checks passed"; then
        pass "$name under the layer"
    else
        skip "$name under the layer" "$(printf '%s' "$output" | grep -m1 "SKIP" | sed 's/.*SKIP *//')"
    fi
    suite_notes "$output"
done
reporting=0

fi

if in_tier suites && first_shard; then
step "the probes' light over the ray suites"
# The suites that put crowds, skinned figures and instance streams into the
# rays, again with the probes on (AE3D_GI=rt, #537): every instance's record
# is read by a probe's ray -- a crowd's pose frames, a posed figure's
# vertices -- where a wrong address loses the device. GI_AUTO keeps a
# software rasterizer on the sky's light, so nothing else here runs them.
for name in test_ray_shadows test_ray_occlusion; do
    if ! built_ok "$name"; then
        skip "$name with the probes" "did not build"
        continue
    fi
    if ! have_display; then
        skip "$name with the probes" "no display"
        continue
    fi
    output="$(AE3D_GI=rt AE3D_FRAMES="$FRAMES" bounded "$RUN_LIMIT" ./build/"$name" 2>&1)"
    probes_status=$?
    if [ "$probes_status" -ne 0 ]; then
        fail "$name with the probes$(died_on "$probes_status")"
        printf '%s\n' "$output" | sed 's/^/        /' | tail -10
    elif printf '%s' "$output" | grep -q "all checks passed"; then
        pass "$name with the probes"
    elif printf '%s' "$output" | grep -q "SKIP" && ! printf '%s' "$output" | grep -q "FAIL"; then
        skip "$name with the probes" "$(printf '%s' "$output" | grep -m1 "SKIP" | sed 's/.*SKIP *//')"
    else
        fail "$name with the probes"
        printf '%s\n' "$output" | sed 's/^/        /' | head -20
    fi
done

fi

run_example() {   # run_example <name>
    # Two full pools' worth on software Vulkan (#2234). The default 300
    # mannequins cost 299 s and then timed out at 300 s. Keep all ten
    # frames and the twelve full characters available for handovers.
    if [ "$1" = horde_strike ]; then
        local -x AE3D_CROWD="${AE3D_CROWD:-24}"
    fi
    AE3D_FRAMES="$EXAMPLE_FRAMES" bounded "$RUN_LIMIT" ./build/"$1"
}

if in_tier apps && { first_shard || [ -z "$SCENES" ]; }; then
step "examples build and run"
# The scenes' tools are built in the same pass when the scenes run:
# build_together starts from a clean status directory, so a later call would
# forget that the examples built.
scene_tools=""
if [ -n "$SCENES" ]; then
    scene_tools="tools/ae3d_bench.ae tools/measure_scene.ae tools/ae3d_agent.ae tools/ae3d_view.ae tools/critique_scene.ae tools/zombie_street.ae tools/bake_impostor.ae tools/fold_changes.ae tools/scene_parity.ae"
fi
# Unoptimised too, as the suites: thirteen of the twenty-one examples run
# their ten frames in the same time either way and compile in half of it;
# the eight that build a world at start-up (2 to 5 times slower so) are
# marked `// ci: optimised`.
export SUITE_CFLAGS=-O0
examples="$(example_sources)"
examples_built="$examples $scene_tools"
# Against the engine built once, as the suites are. Compiled into each of
# them again, it was 21 of linux-apps' 40 minutes: 41 programs, 4,941 s of
# compiling on four cores (run of 08a5f50c). The marked ones get -O2 for
# their own code, and the engine in the library is optimised for all.
smoke_targets=""
lib_users="$examples_built"
engine_library_start
export AE3D_CI_LIB_DIR
if [ -n "${AE3D_CI_LIB_DIR:-}" ]; then
    classify_builds $examples_built || fail "classifying examples"
    examples_built="$source_only $against_lib"
fi
build_together $examples_built
engine_library_said
unset SUITE_CFLAGS AE3D_CI_LIB_DIR
for example in $examples; do
    name=${example##*/}
    name=${name%.ae}
    if ! built_ok "$name"; then
        fail "$name (build)"
        sed 's/^/        /' "$BUILD_DIR/$name.log" | head -20
        continue
    fi
    if build_diagnostics "$BUILD_DIR/$name.log"; then
        fail "$name (build warnings or errors)"
        grep -E "warning|^error|In function|inlined from" "$BUILD_DIR/$name.log" | sed 's/^/        /' | head -30
        continue
    fi
    if ! have_display; then
        skip "$name" "no display"
        continue
    fi
    run_example "$name" >/tmp/ae3d_run.log 2>&1
    example_status=$?
    if [ "$example_status" -eq 124 ]; then
        fail "$name (still running after ${RUN_LIMIT}s)"
        sed 's/^/        /' /tmp/ae3d_run.log | tail -10
    elif [ "$example_status" -eq 0 ]; then
        pass "$name"
    else
        fail "$name"
        sed 's/^/        /' /tmp/ae3d_run.log | head -20
    fi
done

fi

if [ -n "$SCENES" ] && in_tier apps && first_shard; then
    . "$ROOT/scripts/ci_scenes.sh"
elif in_tier apps && first_shard; then
    step "showcase scenes"
    skip "the street, the demo scene, the impostor atlas, renderer parity" "the local gate's; AE3D_CI_SCENES=1 runs them here"
fi

# The editor runs on either renderer, so both are checked: the Vulkan option
# used to report Vulkan and build an OpenGL renderer, which no OpenGL-only run
# could have caught.
# A number off the editor's report, or one no bound passes when the line is
# missing: a report without its play lines fails rather than reads as zero.
play_number() {   # play_number <key>
    play_value="$(sed -n "s/^$1 //p" "$report")"
    echo "${play_value:-999999999}"
}

check_editor_run() {
    editor_backend="$1"
    editor_scene="${2:-components}"
    name="ae3d_editor ($editor_backend)"
    if [ "$editor_scene" != "components" ]; then
        name="ae3d_editor ($editor_backend, $editor_scene)"
    fi
    report="$(mktemp)"
    snapshot="$(mktemp -t ae3d_shot.XXXXXX).png"
    log="$(mktemp)"
    # A bounded run ends itself; the timeout is only a backstop so a hang
    # fails the step rather than blocking it. Under Xvfb and llvmpipe a run
    # draws at one frame a second and is ready after 13 to 33 seconds, by
    # the runner: 90 seconds killed a run that was still drawing (#514).
    # Never onto the desktop. A run of this file opened an editor window per
    # backend per scene and took the keyboard with it, which makes it unusable
    # beside anything else. The window still exists and still answers the test
    # server; it is only never ordered to the front.
    # Every run plays too (#476): a host and two clients from the first
    # frame, each world drawn in turn, then measured and stopped before the
    # rest of the report is taken.
    # The profile names each stage and every frame, so a run the backstop
    # kills says where it stopped: its tail is printed with the failure.
    AETHER_UI_HEADLESS=1 \
    AE3D_EDITOR_PROFILE=1 \
    AE3D_EDITOR_BACKEND="$editor_backend" \
    AE3D_EDITOR_FRAMES=30 \
    AE3D_EDITOR_PLAY=2 \
    AE3D_EDITOR_SCENE="$editor_scene" \
    AE3D_EDITOR_SNAPSHOT="$snapshot" \
    AE3D_EDITOR_REPORT="$report" \
        timeout 180 ./build/ae3d_editor >"$log" 2>&1
    status=$?
    if grep -q 'no Vulkan driver' "$log"; then
        skip "$name" "$(sed -n 's/.*no Vulkan driver (\(.*\)),.*/\1/p' "$log" | head -1)"
        rm -f "$report" "$snapshot" "$log"
        return
    fi
    if [ "$status" -ne 0 ]; then
        fail "$name (exited $status)"
        tail -n 25 "$log" | sed 's/^/        /'
    elif [ ! -s "$report" ]; then
        fail "$name (wrote no report)"
    elif [ ! -s "$snapshot" ]; then
        fail "$name (wrote no viewport snapshot)"
    elif ! snapshot_is "$snapshot" "$(sed -n 's/^viewport //p' "$report")"; then
        # The snapshot is the frame the renderer produced, so its size is the
        # size the scene was rendered at. On the GPU path that is the
        # framebuffer's, in pixels; a snapshot that came back the canvas's size
        # in points is the viewport quietly rendering at half resolution on a
        # HiDPI screen, which looks like a slightly soft picture and nothing
        # else says a word.
        fail "$name (snapshot is $(snapshot_size "$snapshot"), the scene was rendered at $(sed -n 's/^viewport //p' "$report"))"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^backend //p' "$report")" != "$editor_backend" ]; then
        fail "$name (rendered with $(sed -n 's/^backend //p' "$report"))"
    elif ! grep -q '^frames 30$' "$report"; then
        fail "$name (did not reach 30 frames)"
        sed 's/^/        /' "$report"
    elif ! grep -qE '^models [0-9]+$' "$report" || \
         [ "$(sed -n 's/^models //p' "$report")" -lt 5 ]; then
        fail "$name (scene did not build)"
    elif [ "$(sed -n 's/^water //p' "$report")" != "1" ] || \
         [ "$(sed -n 's/^voxels //p' "$report")" != "1" ] || \
         [ "$(sed -n 's/^lights //p' "$report")" != "2" ] || \
         [ "$(sed -n 's/^scripted //p' "$report")" != "1" ] || \
         [ "$(sed -n 's/^bodies //p' "$report")" != "1" ] || \
         [ "$(sed -n 's/^figures //p' "$report")" != "2" ] ||          [ "$(sed -n 's/^motion_figures //p' "$report")" != "1" ]; then
        # The bodies count is the physics record on the cube: in the
        # roundtrip scene it has been through the file and back. The two
        # lights are a point and a spot, each standing for a light of its
        # own: every marker in a loaded scene used to stand for the same
        # one, so a scene of many lights came back lit by one.
        fail "$name (component types did not build)"
        sed 's/^/        /' "$report"
    elif [ "$editor_scene" = "roundtrip" ] && \
         [ "$(sed -n 's/^sky //p' "$report")" != "resources/sky/dusk.png" ]; then
        # The scene was given a sky from an image before it was saved. A dash
        # here is the file dropping it, which is what every program's scene
        # (five of the examples set a sky) lost on the way into the editor.
        fail "$name (the sky image did not survive the file: $(sed -n 's/^sky //p' "$report"))"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^motion_stuck //p' "$report")" != "0" ]; then
        # The humanoid on its muscles: it stands when the scene is simulated,
        # a blow to the chest knocks it down, and stopped, its bones are back
        # where they were.
        fail "$name (natural motion: $(sed -n 's/^motion_stuck //p' "$report") of stand, fall, put back failed)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^figure_stuck //p' "$report")" != "0" ]; then
        # The figure plays its clip while the scene is simulated: in the
        # roundtrip scene, the clip the file carried.
        fail "$name (the figure did not play while simulated)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^simulation_stuck //p' "$report")" != "0" ]; then
        # Simulate runs the scene's bodies in the editor's engine and, stopped,
        # puts every model back where it stood. The cube either did not fall
        # (the world never stepped under the editor) or did not come back.
        fail "$name (the simulation did not run, or did not put the scene back)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^viewport_path //p' "$report")" = "gpu-unbuilt" ]; then
        # The GPU path was taken and the renderer was never built on it, so the
        # viewport is a rectangle that never draws. Nothing else notices: the
        # report is written, the run ends, and every counter in it reads zero.
        fail "$name (the GPU viewport was chosen and never built)"
        sed 's/^/        /' "$report"
    elif [ "$(uname -s)" = "Darwin" ] && \
         [ "$(sed -n 's/^backend //p' "$report")" = "opengl" ] && \
         [ "$(sed -n 's/^viewport_path //p' "$report")" != "gpu" ]; then
        # Every Mac has a GL device, so a blit here is a silent fall back to
        # reading the framebuffer to the CPU every frame and rendering the
        # viewport at half resolution. Both look right in a snapshot.
        #
        # OpenGL only: Vulkan cannot draw into a GL context, so it keeps the
        # framebuffer of its own and the blit that shows it.
        fail "$name (fell back to the blit viewport: $(sed -n 's/^viewport_path //p' "$report"))"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^stuck_rows //p' "$report")" != "0" ]; then
        # A row that records an undo step and moves its own readout looks exactly
        # like a row that works. Nine of them did that and nothing else.
        fail "$name ($(sed -n 's/^stuck_rows //p' "$report") inspector row(s) change nothing)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^blind_fields //p' "$report")" != "0" ]; then
        # A number field that applies its value but never shows it is a row the
        # user cannot read, and stuck_rows cannot see it: that check drives the
        # property directly and never looks at the control.
        fail "$name ($(sed -n 's/^blind_fields //p' "$report") number field(s) do not show their value)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^mis_styled //p' "$report")" != "0" ]; then
        # A class the sheet never defines styles nothing at all, and the widget
        # renders in the toolkit's default: a button that looks like somebody
        # meant to leave it plain. Nothing in the widget tree says otherwise.
        fail "$name ($(sed -n 's/^mis_styled //p' "$report") styled widget(s) are not painted what the theme asks for)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^chip_wrong //p' "$report")" != "0" ]; then
        # The three colour sliders never show the colour they add up to, so the
        # chip beside them is the only place it appears. A chip that is never
        # painted looks exactly like one showing a dark material.
        fail "$name (the colour chip is not the material's colour)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^unreached_by_edit //p' "$report")" != "0" ]; then
        # An edit reaches everything selected, not just the row the inspector
        # happens to be showing. The property paths always wrote to the set;
        # nothing could put two things in it until the toolkit could report a
        # modifier, so nothing had ever checked the second one was written to.
        fail "$name (an edit did not reach every selected object)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^unundone_scripts //p' "$report")" != "0" ]; then
        # Attaching a behaviour that records nothing leaves the next undo to
        # step back through whatever came before it, the same fault the gizmo
        # drag had.
        fail "$name ($(sed -n 's/^unundone_scripts //p' "$report") behaviour(s) cannot be undone)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^first_fps //p' "$report")" -lt 1 ]; then
        # The first frame rate the bar ever shows. It opened on 0 and climbed
        # through 1 and 2, because nothing was written until an interval had
        # been measured and the running average started from nothing: the first
        # thing the editor told anyone was that it managed two frames a second.
        # The editor writes down what it showed first, because by the time a
        # driver can ask, the average has climbed to something plausible.
        #
        # Zero, and nothing above it. The first measured interval is genuinely
        # variable, because the first frames of a run do the work of first
        # frames: it reads anywhere from 5 to 28 here between runs of the same
        # scene, and a threshold above that measures the machine rather than
        # the editor. Zero is the defect itself and cannot be reached while the
        # bar waits for a measurement, so this fails on the regression and on
        # nothing else.
        fail "$name (the bar opened on $(sed -n 's/^first_fps //p' "$report") fps)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^shading_disagrees //p' "$report")" != "0" ]; then
        # The switches are a scene-wide control over per-model uniforms, so the
        # two drift apart in both directions: a model added after a switch was
        # flipped never got it, and a loaded scene brings settings the panel
        # knows nothing about.
        fail "$name ($(sed -n 's/^shading_disagrees //p' "$report") model setting(s) disagree with the shading panel)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^unreached_shading //p' "$report")" != "0" ]; then
        # A shading switch that sets a global and reaches no model looks
        # exactly like one that works: the only witness is a frame nobody
        # compares. Each is flipped and the model asked what it now carries.
        fail "$name ($(sed -n 's/^unreached_shading //p' "$report") shading switch(es) reach no model)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^silent_drags //p' "$report")" != "0" ]; then
        # Checked before the undo count, because it is the other explanation
        # for it: a drag that never reaches the model leaves the model where it
        # started, and the undo after it steps back through whatever came
        # before and moves it away. Reported apart so a failure names the gizmo
        # or the history rather than leaving the reader to guess (#198).
        fail "$name ($(sed -n 's/^silent_drags //p' "$report") gizmo drag(s) moved nothing)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^unundone_drags //p' "$report")" != "0" ]; then
        # A drag of the gizmo that records nothing leaves the next undo to step
        # back through whatever came before it and put that back instead.
        fail "$name ($(sed -n 's/^unundone_drags //p' "$report") gizmo drag(s) cannot be undone)"
        sed 's/^/        /' "$report"
    elif [ "$(sed -n 's/^idle_actions //p' "$report")" != "0" ]; then
        # Duplicate, delete, frame selection and the three scripts, each asked
        # for its effect: a button that dispatches to nothing looks exactly like
        # one that works when the only witness is a person watching.
        fail "$name ($(sed -n 's/^idle_actions //p' "$report") action(s) do nothing)"
        sed 's/^/        /' "$report"
    elif grep -q '^selected none$' "$report"; then
        fail "$name (nothing selected)"
        sed 's/^/        /' "$report"
    elif [ "$(play_number play_views)" != "3" ] || [ "$(play_number play_welcomed)" != "2" ]; then
        # Play as a host and two clients: each of the three worlds drawn
        # through the viewport in the bounded run's frames, and both clients
        # welcomed over the loopback's 60 ms and 2% loss.
        fail "$name (play: $(play_number play_views) of 3 worlds drawn, $(play_number play_welcomed) of 2 clients welcomed)"
        sed 's/^/        /' "$report"
    elif [ "$(play_number play_prediction_um)" -gt 10000 ] || \
         [ "$(play_number play_own_um)" -gt 1000 ] || \
         [ "$(play_number play_remote_um)" -gt 10000 ]; then
        # Every player walked and stood: what a client predicted is what the
        # host did, within a centimetre, as tests/test_players.ae holds it;
        # at rest its own player within a millimetre of the host's, and the
        # others it draws within a centimetre.
        fail "$name (play: players off the host's -- reconciled $(play_number play_prediction_um) um, own $(play_number play_own_um) um, others $(play_number play_remote_um) um)"
        sed 's/^/        /' "$report"
    elif [ "$(play_number play_focus)" != "1" ]; then
        # W held in client 2's view walks client 2's player over a metre, and
        # no other a centimetre.
        fail "$name (play: the keys did not walk the player in view, and only it -- it went $(play_number play_walked_mm) mm, player $(play_number play_strayed) $(play_number play_strayed_mm) mm; another stood $(play_number play_near_mm) mm from its way, all at rest after $(play_number play_settled) steps)"
        sed 's/^/        /' "$report"
    elif [ "$(play_number play_leaked)" != "0" ] || [ "$(play_number play_restored)" != "1" ]; then
        # Stop lets every session, world, player and floor go -- the
        # renderer's models and the editor's engine's objects back to what
        # they were -- and puts every networked row where it stood.
        fail "$name (play: Stop left $(play_number play_leaked) behind, or the scene not put back)"
        sed 's/^/        /' "$report"
    else
        pass "$name"
        sed 's/^/        /' "$report"
    fi
    rm -f "$report" "$snapshot" "$log"
}

if in_tier apps && editor_shard; then
step "editor"
# A print left in from working something out ships silently: it goes to the
# editor's own console, where it looks like a message the editor meant to
# write, and nothing else in this file reads that console. One did ship, and
# was found in a screenshot taken for another reason.
if grep -n "DBG" editor/editor.ae >/tmp/ae3d_debug.log; then
    fail "ae3d_editor (debug prints)"
    sed 's/^/        /' /tmp/ae3d_debug.log | head -5
else
    pass "ae3d_editor (debug prints)"
fi

UI_ROOT="${AETHER_UI_ROOT:-$ROOT/../aether-ui}"
# GTK draws its window through GL, GLES first. Mesa's software GLES has no
# half-float vertex data, so GTK's GL renderer did not start on a runner and
# every frame of the editor's window was painted by cairo on the CPU: 600 to
# 850 ms a frame, the editor at one frame a second, and its step fourteen
# minutes of a Linux run (#516). llvmpipe's desktop GL has what the renderer
# needs; GTK 4.14 takes it when asked.
if [ "$(uname -s)" = "Linux" ]; then
    export GDK_DEBUG="${GDK_DEBUG:+$GDK_DEBUG,}gl-prefer-gl"
fi
# The viewport at half its size on a runner, the composite scaling it up, as
# every suite and example there draws at a quarter of theirs: what costs a
# software rasteriser is the pixels it shades, and the editor's frame at full
# size was 600 to 850 ms of shadows and scene (#518). The local gate draws it
# whole.
editor_scale_was="${AE3D_RENDER_SCALE:-}"
if [ "$TIER" != all ]; then export AE3D_RENDER_SCALE="${AE3D_RENDER_SCALE:-50}"; fi
# And its sun's shadow cascades at half their texels, a quarter of the
# pixels: the shadow pass was 297 of a 930 ms frame under the software
# rasteriser, the driver's pressing the editor at one frame a second.
editor_shadow_was="${AE3D_SHADOW_SIZE:-}"
if [ "$TIER" != all ]; then export AE3D_SHADOW_SIZE="${AE3D_SHADOW_SIZE:-1024}"; fi
if [ ! -f "$UI_ROOT/ui/module.ae" ]; then
    skip "ae3d_editor" "aether-ui not found at $UI_ROOT"
elif ! have_display; then
    skip "ae3d_editor" "no display"
else
    # From nothing, not from whatever build.sh left behind. The editor builds
    # the engine library itself when it is missing, and it did that with a
    # different set of libraries than build.sh did: every run here passed
    # because build.sh had already built the library, and building the editor
    # first in a clean checkout failed on zlib.
    rm -f build/libae3d_native.* build/libae3d_native
    if ! ./editor/build_editor.sh >/tmp/ae3d_build.log 2>&1; then
        fail "ae3d_editor (build)"
        sed 's/^/        /' /tmp/ae3d_build.log | head -20
    elif grep -qE "warning|^error" /tmp/ae3d_build.log; then
        # Every other build in this file is gated on warnings and this one was
        # not, so an unused variable in the largest Aether source in the repo
        # went through ci without a word.
        fail "ae3d_editor (build warnings or errors)"
        grep -E "warning|^error|In function|inlined from" /tmp/ae3d_build.log | sed 's/^/        /' | head -30
    else
        sed -n 's/^built: /        /p' /tmp/ae3d_build.log
        # The roundtrip scene is this one saved and loaded again before the
        # run starts, so its report describes what came BACK, held to every
        # check the scene as built is and the sky besides: a scene that drops
        # a component on the way through the file shows up as a count that
        # fell. A runner runs it alone on OpenGL, since it fails wherever the
        # scene as built would; the local gate runs both, which says which of
        # the two broke.
        # Each run's failures are its backend's: on OpenGL they report and
        # do not gate (#1129), and the roundtrip, which is the scene file's
        # check and no renderer's, runs on Vulkan too so that it still gates.
        editor_backends="opengl vulkan"
        [ "$TIER" = all ] || editor_backends="vulkan"
        for editor_backend in $editor_backends; do
            [ "$CI_GL" = report ] && [ "$editor_backend" = opengl ] && reporting=1
            check_editor_run "$editor_backend"
            reporting=0
        done
        # The scene through the file and back is the editor's, whichever
        # backend draws it: Vulkan's where OpenGL reports (#1129).
        roundtrip_backend=opengl
        [ "$CI_GL" = report ] && roundtrip_backend=vulkan
        check_editor_run "$roundtrip_backend" roundtrip

        # A quoted shader in a gpuview with nothing else of the engine
        # (ae3d.glpass), its frames held to the same functions run here. It
        # is OpenGL's, and reports with it. GTK draws nothing in a window that
        # is never shown, so only macOS's is headless.
        view_headless=0
        [ "$(uname -s)" = Darwin ] && view_headless=1
        [ "$CI_GL" = report ] && reporting=1
        if ! ./editor/build_editor.sh examples/ui/shader_view.ae shader_view >/tmp/ae3d_view.log 2>&1 ||
            grep -qE "warning|^error" /tmp/ae3d_view.log; then
            fail "shader_view (build)"
            sed 's/^/        /' /tmp/ae3d_view.log | head -20
        elif ! AETHER_UI_HEADLESS=$view_headless AE3D_SHADER_VIEW_CHECK=1 timeout 120 ./build/shader_view >/tmp/ae3d_view.log 2>&1; then
            fail "shader_view"
            sed 's/^/        /' /tmp/ae3d_view.log | tail -20
        elif grep -q SKIP /tmp/ae3d_view.log; then
            skip "shader_view" "aether-ui has no OpenGL view here"
        else
            pass "shader_view"
        fi
        reporting=0

        # The same on Vulkan (ae3d.vkpass), into the toolkit's own panel or,
        # where it has none (GTK), images it is handed, shared or copied; and
        # on a Mac on Metal (ae3d.mtlpass). shader_panel leaves the way to
        # ae3dui.panel, and has two panels.
        for view in shader_view_vulkan shader_view_metal shader_panel; do
            if [ "$view" = shader_view_metal ] && [ "$(uname -s)" != "Darwin" ]; then continue; fi
            if ! ./editor/build_editor.sh examples/ui/$view.ae $view >/tmp/ae3d_$view.log 2>&1 ||
                grep -v aether_vulkan.c /tmp/ae3d_$view.log | grep -qE "warning:|^error"; then
                fail "$view (build)"
                sed 's/^/        /' /tmp/ae3d_$view.log | head -20
            elif ! AETHER_UI_HEADLESS=$view_headless AE3D_SHADER_VIEW_CHECK=1 timeout 120 ./build/$view >/tmp/ae3d_$view.log 2>&1; then
                fail "$view"
                sed 's/^/        /' /tmp/ae3d_$view.log | tail -20
            elif grep -q SKIP /tmp/ae3d_$view.log; then
                skip "$view" "$(sed -n 's/.*SKIP //p' /tmp/ae3d_$view.log | head -1)"
            else
                pass "$view"
            fi
        done

        # A name the editor shares with the toolkit it imports is bound
        # differently inside the ui.window block than outside it, silently, and
        # that is how the Undo button came to step the toolkit's empty stack.
        collide_log="$(mktemp)"
        if ! ./build.sh tools/check_ui_names.ae >"$collide_log" 2>&1; then
            fail "ae3d_editor (names, build)"
            sed 's/^/        /' "$collide_log" | head -12
        elif AETHER_UI_ROOT="$UI_ROOT" ./build/check_ui_names >"$collide_log" 2>&1; then
            pass "ae3d_editor (names)"
        else
            fail "ae3d_editor (names)"
            sed 's/^/        /' "$collide_log" | head -12
        fi
        rm -f "$collide_log"

        # Everything above reads the report the editor writes about itself, and
        # that report comes from calling the handlers directly. A button that
        # cannot be hit, a field whose callback is not wired, a row that does
        # not respond to a click: all of them pass. So this presses the real
        # widgets through aether-ui's driver and asks the tree what changed.
        if ! have_display; then
            skip "ae3d_editor (driver)" "no display"
        elif ! ./build.sh tools/drive_editor.ae >/tmp/ae3d_driver_build.log 2>&1; then
            fail "ae3d_editor (driver, build)"
            sed 's/^/        /' /tmp/ae3d_driver_build.log | head -12
        else
            # Both backends in the local gate. The report checks have always
            # run on each, but nothing had ever pressed a widget on the Vulkan
            # one, and the editor's controls reach the renderer through a
            # vtable that only a real click exercises. A runner drives the
            # default backend, Vulkan, alone: each drive is five minutes under
            # a software rasteriser (#511), and the bounded runs above still
            # hold both backends there.
            driver_backends="opengl vulkan"
            [ "$TIER" = all ] || driver_backends="vulkan"
            for driver_backend in $driver_backends; do
                [ "$CI_GL" = report ] && [ "$driver_backend" = opengl ] && reporting=1
                driver_log="$(mktemp)"
                # A backstop, as the editor's own runs have: an editor that
                # stops answering fails this step with its log, rather than
                # holding the runner until the job's limit cancels it and
                # takes every result after it along.
                # Line-buffered where coreutils' stdbuf is: the driver's
                # output to a file is block-buffered, so a drive the timeout
                # killed left no line saying how far it got.
                line_buffered=""
                command -v stdbuf >/dev/null 2>&1 && line_buffered="stdbuf -oL -eL"
                # A drive takes 100 to 136 s on a runner. One still going after
                # DRIVE_READ seconds is hung, and it may be the drive that is:
                # three hung before their first line, where it only asks for
                # trees, each with 3 s to answer (#2052). So its own threads
                # are read before the backstop kills it.
                DRIVE_READ=420
                drive_threads="$(mktemp)"
                ( sleep "$DRIVE_READ"
                  command -v gdb >/dev/null 2>&1 || exit 0
                  as_root=""
                  sudo -n true 2>/dev/null && as_root="sudo -n"
                  for drive_pid in $(pgrep -x drive_editor 2>/dev/null); do
                      $as_root gdb -batch -nx -p "$drive_pid" -ex "thread apply all bt 30" >>"$drive_threads" 2>&1
                  done ) >/dev/null 2>&1 &
                drive_reader=$!
                timeout 600 $line_buffered ./build/drive_editor --backend "$driver_backend" \
                        --port 8797 >"$driver_log" 2>&1
                driver_status=$?
                pkill -P "$drive_reader" 2>/dev/null
                kill "$drive_reader" 2>/dev/null
                wait "$drive_reader" 2>/dev/null
                if [ -s "$drive_threads" ]; then
                    echo "        --- the drive's own threads, ${DRIVE_READ} s in (gdb) ---"
                    if grep -qE '^#' "$drive_threads"; then
                        grep -E '^Thread|^#' "$drive_threads" | head -80 | sed 's/^/        /'
                    else
                        tail -12 "$drive_threads" | sed 's/^/        /'
                    fi
                fi
                rm -f "$drive_threads"
                # A drive the backstop stopped leaves its editor running, cut
                # off from the driver that would have stopped it: where its
                # threads are is the reason it stopped answering. Read with
                # gdb where there is one (Linux; macOS's driver samples the
                # editor itself), then stopped.
                if [ "$driver_status" -eq 124 ]; then
                    for editor_pid in $(pgrep -x ae3d_editor 2>/dev/null); do
                        if command -v gdb >/dev/null 2>&1; then
                            # Attaching to a process that is not gdb's child
                            # takes privilege under Yama (a runner's default):
                            # sudo where it asks for no password.
                            as_root=""
                            sudo -n true 2>/dev/null && as_root="sudo -n"
                            echo "        --- the editor's threads, after the drive's timeout (gdb) ---"
                            gdb_said="$($as_root gdb -batch -nx -p "$editor_pid" -ex "thread apply all bt 30" 2>&1)"
                            # No thread in what it said: why, then (it could
                            # not attach, or the editor had gone).
                            if printf '%s\n' "$gdb_said" | grep -qE '^#'; then
                                printf '%s\n' "$gdb_said" | grep -E '^Thread|^#' | head -150 | sed 's/^/        /'
                            else
                                printf '%s\n' "$gdb_said" | tail -12 | sed 's/^/        /'
                            fi
                        fi
                        kill "$editor_pid" 2>/dev/null
                    done
                fi
                if [ "$driver_status" -eq 0 ]; then
                    pass "ae3d_editor (driver, $driver_backend)"
                    grep '^slowest' "$driver_log" | sed 's/^/        /'
                else
                    fail "ae3d_editor (driver, $driver_backend)"
                    # The failing lines, not the first twenty. The driver runs
                    # more checks than that now, so the head of its log is all
                    # the ones that passed and a failure two thirds of the way
                    # down was reported as a wall of ok with no reason in it.
                    grep -E 'FAIL|Error|error:' "$driver_log" \
                        | sed 's/^/        /' | head -12
                    # And the driver's own last words, which say WHY when the
                    # run never got to a check: "never answered /widgets" and
                    # the editor's output behind it. The greps above matched
                    # only the toolkit's warnings (an "Error" in a GTK
                    # message) the first time the editor ran on Linux, and
                    # the reason -- no test server on that backend -- was in
                    # the line they skipped.
                    grep -E 'never answered|could not find|no editor at|driver:' "$driver_log" \
                        | sed 's/^/        /' | head -6
                    # And the last checks it reached, which say where a drive
                    # that never finished stopped (the editor's ALSA and
                    # toolkit chatter left out).
                    echo "        --- the drive's last lines ---"
                    grep -vE '^ALSA lib|Gtk-WARNING|libEGL warning' "$driver_log" \
                        | tail -8 | sed 's/^/        /'
                    tail -3 "$driver_log" | sed 's/^/        /'
                    # On a runner the whole log is the only way to read what
                    # led up to a failure -- which checks passed before the
                    # stroke that sculpted nothing, what the editor printed
                    # between them -- since nothing else of the run survives.
                    # Bounded, and only here; a local run has the file.
                    if [ -n "${CI:-}" ]; then
                        echo "        --- the driver's log ---"
                        head -300 "$driver_log" | sed 's/^/        /'
                    fi
                fi
                rm -f "$driver_log"
                reporting=0
            done
        fi
    fi
fi

if [ -n "$editor_scale_was" ]; then export AE3D_RENDER_SCALE="$editor_scale_was"; else unset AE3D_RENDER_SCALE; fi
if [ -n "$editor_shadow_was" ]; then export AE3D_SHADOW_SIZE="$editor_shadow_was"; else unset AE3D_SHADOW_SIZE; fi
fi

if in_tier suites && benchmarks="$(benchmark_sources)" && [ -n "$benchmarks" ]; then
step "benchmarks"
# A shared runner is not a machine anyone should take a timing from, and a
# software rasteriser needs orders of magnitude longer per frame than the
# hardware these numbers describe. On CI the benchmarks run briefly, as smoke
# tests; AE3D_BENCH_FRAMES unset gives the counts the numbers were measured at.
if [ -n "${CI:-}" ]; then
    export AE3D_BENCH_FRAMES="${AE3D_BENCH_FRAMES:-10}"
    export AE3D_BENCH_CROWD="${AE3D_BENCH_CROWD:-4096}"
    # Even at 320 by 180, 24 frames of the full street exceeded 300 s on
    # llvmpipe. Exercise the first frame and two moving frames both ways.
    # test_passes_apart checks every frame with and without the prepass.
    export AE3D_BENCH_RECORD_WARM="${AE3D_BENCH_RECORD_WARM:-1}"
    export AE3D_BENCH_RECORD_FRAMES="${AE3D_BENCH_RECORD_FRAMES:-2}"
    export AE3D_BENCH_RECORD_DIVISOR="${AE3D_BENCH_RECORD_DIVISOR:-6}"
    export AE3D_BENCH_BLOCKS="${AE3D_BENCH_BLOCKS:-1}"
    # Every texture path, both storage modes and three passes, on a
    # smaller fixture. Local benchmarks still use 200 1024px textures.
    export AE3D_BENCH_MODELS="${AE3D_BENCH_MODELS:-12}"
    export AE3D_BENCH_SIZE="${AE3D_BENCH_SIZE:-256}"
fi
if [ -n "${smoke_library:-}" ] && [ -n "${smoke_targets:-}" ]; then
    export AE3D_CI_LIB_DIR="$smoke_library"
fi
build_together $benchmarks
unset AE3D_CI_LIB_DIR
: >"$BUILD_DIR/bench-times"
for bench in $benchmarks; do
    [ -e "$bench" ] || continue
    name=${bench##*/}
    name=${name%.ae}
    if ! built_ok "$name"; then
        fail "$name (build)"
        sed 's/^/        /' "$BUILD_DIR/$name.log" | head -20
        continue
    fi
    if build_diagnostics "$BUILD_DIR/$name.log"; then
        fail "$name (build warnings or errors)"
        continue
    fi
    bench_started=$SECONDS
    if output="$(AE3D_WIDTH= AE3D_HEIGHT= bounded "$RUN_LIMIT" ./build/"$name" 2>&1)"; then
        pass "$name"
        printf '%s\n' "$output" | sed 's/^/        /'
    else
        fail "$name"
        printf '%s\n' "$output" | sed 's/^/        /' | head -20
    fi
    echo "$((SECONDS - bench_started)) $name" >>"$BUILD_DIR/bench-times"
done
if [ -s "$BUILD_DIR/bench-times" ]; then
    printf '        slowest benchmarks:'
    sort -rn "$BUILD_DIR/bench-times" | head -3 | awk '{ printf " %s %d s", $2, $1 }'
    printf '\n'
fi

fi

# leaks stops the target and reads its heap, which needs a debugger attach that
# some sandboxes deny: the process ends up stopped and neither side moves again.
# AE3D_SKIP_LEAKS=1 is for those, and CI never sets it.
if [ -n "${AE3D_SKIP_LEAKS:-}" ]; then
    step "leak check, headless suites"
    skip "all" "AE3D_SKIP_LEAKS is set"
elif command -v leaks >/dev/null 2>&1 && in_tier leaks; then
    step "leak check, headless suites"
    # Run JOBS at a time, each into a file of its own, and judged in order
    # after: one at a time they were half of the macOS runner's minutes, and
    # what a leak run reports is the heap at exit, which a neighbour cannot
    # change.
    leak_targets=""
    for suite in tests/test_*.ae benchmarks/bench_*.ae; do
        [ -e "$suite" ] || continue
        name=${suite##*/}
        name=${name%.ae}
        [ -x "build/$name" ] && leak_targets="$leak_targets $name"
    done
    # Start the longest observed suites first. Otherwise a long suite
    # late in the alphabet can leave the other workers idle for minutes.
    # Keep the execution set and the reporting order independent of time.
    # One whose only run is this one has no time yet: the few marked
    # `// ci: optimised` are the long ones, a minute as good a guess as any.
    seed_leak_times $owed_verdicts
    if ordered="$(printf '%s\n' "${suite_times:-}" | bash scripts/order_leaks.sh $leak_targets)" &&
       [ -n "$ordered" ]; then
        leak_targets="$ordered"
    fi
    run_leak_pool $leak_targets
    judge_owed_runs
    run_clocked_suites
    . scripts/read_leak_report.sh
    for suite in tests/test_*.ae benchmarks/bench_*.ae; do
        [ -e "$suite" ] || continue
        name=${suite##*/}
        name=${name%.ae}
        [ -x "build/$name" ] || continue
        # Only allocations this code lost count, judged by whose stack they are
        # on rather than by how leaks labelled them.
        #
        # A program that opens a window produces two kinds of noise it cannot do
        # anything about. NSXPCConnection retain cycles inside the window
        # server's machinery come back as ROOT CYCLE, which is easy to exclude.
        # But destroying the window also lets AppKit strand a stray NSArray
        # inside its own accessibility teardown, and that arrives as a ROOT
        # LEAK, intermittently. Counting ROOT LEAK lines would make this flaky.
        #
        # Asking whether the binary appears anywhere in the stack does not
        # separate them either: AppKit stranded that array under
        # glfwDestroyWindow, which main called, so main is in its stack too.
        # What tells them apart is how far the binary's frame is from the
        # allocation. Something this code lost was allocated a frame or two
        # below its own call; AppKit's stray has ten Apple frames in between.
        #
        # So a leak counts when a frame within four of the allocation is in
        # this binary. That is what lets the suites using ae3d.engine be
        # checked at all: they were skipped wholesale for opening a window, and
        # the exclusion was hiding a lost model in each of them.
        if ! read_leak_report "$name"; then
            fail "$name (incomplete leak report)"
            printf '%s\n' "$output" | tail -n 20 | sed 's/^/        /'
            continue
        fi
        if [ "$leak_roots" -eq 0 ]; then
            if [ "$leak_cycles" -gt 0 ]; then
                pass "$name (no lost allocations; $leak_cycles system retain cycle(s) from the GPU context)"
            else
                pass "$name"
            fi
        else
            fail "$name ($report, $leak_roots from this code)"
            # Each lost root's whole stack, down to the allocation: three lines
            # after its heading stopped short of the frames that name what
            # allocated it, and twelve showed one root of a suite's 37 (#774).
            printf '%s' "$output" | awk '/^STACK OF .*ROOT LEAK/ { p = 1 } /^====/ { p = 0 } p' | sed 's/^/        /' | head -400
        fi
    done
    rm -rf "$leak_dir"
fi

printf '\n'
# What OpenGL said, beside the gate and never in it (#1129).
[ "$gl_reported" -gt 0 ] && printf 'ci: %d OpenGL check(s) failed, reported and not gating (AE3D_CI_GL=report)\n' "$gl_reported"
if [ "$failures" -eq 0 ]; then
    printf 'ci: everything passed'
    [ "$skipped" -gt 0 ] && printf ' (%d skipped)' "$skipped"
    printf '\n'
    exit 0
fi
printf 'ci: %d failure(s)' "$failures"
printf '\n'
exit 1
