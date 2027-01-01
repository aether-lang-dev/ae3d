leak_one() {   # leak_one <name>
    # The first pool slot represents the sweep already running. Its
    # parent joins it concurrently, so even a failed sweep releases this
    # slot without relaunching the test or rewriting its heap report.
    if [ "$1" = "${AE3D_ACTIVE_SWEEP:-}" ]; then
        while kill -0 "$AE3D_SWEEP_PID" 2>/dev/null; do sleep 1; done
        return 0
    fi
    # A timeout can truncate the entire pool before ordered reporting.
    # Keep worker progress separate from the heap report we parse below.
    local started=$SECONDS rc=0 executable="${2:-./build/$1}"
    printf '        leaks start %s\n' "$1"
    AE3D_BACKENDS="$LEAK_BACKENDS" AE3D_FRAMES="${FRAMES:-30}" MallocStackLogging=1 bounded "$RUN_LIMIT" leaks --atExit -- "$executable" >"$leak_dir/$1.out" 2>&1 || rc=$?
    printf '        leaks end %s in %d s (exit %d)\n' "$1" "$((SECONDS - started))" "$rc"
    return "$rc"
}

# Independent, headless sweeps, one at a time per shard. Balance and knockdowns
# gate simulated motion, never elapsed time. On macos-3 (50247789146)
# balance took 215 s plus 428 s under leaks. On macos-2 the sky shader
# took 68 s plus 291 s. Its validators need a separate scratch directory.
early_leak_pid=""
early_leak_name=""
finished_early_leaks=""
start_early_leak() {
    # A ready suite may run before the compiler pool drains. Leave the
    # machine clear for any pending isolated measurement.
    [ -z "${isolated:-}" ] || return 0
    [ "$TIER" = leaks ] && [ "$JOBS" -gt 1 ] && [ "${AE3D_CI_GPU:-1}" = 0 ] || return 0
    [ -n "${leak_dir:-}" ] || return 0
    case " $finished_early_leaks $early_leak_name " in *" $1 "*) return 0 ;; esac
    if [ -n "$early_leak_pid" ] && kill -0 "$early_leak_pid" 2>/dev/null; then
        return 0
    fi
    case "$1" in
        # test_envimage only reads fixtures and mutates private copies.
        # Eight eligible Mac jobs through 50501913524 spent a median
        # 32.5 s scanning it after the ordinary pass.
        test_envimage|test_knockdowns|test_balance|test_turn_spot) ;;
        test_determinism)
            # Only the suite may publish a trail. Keep the serial path
            # when the caller supplies a shared destination explicitly.
            [ -z "${AE3D_DETERMINISM_TRAIL:-}" ] || return 0
            ;;
        # Fixed-step motion capture checks read the fixtures in memory.
        # In run 50512209392 this scan took 32 s, with 530 s between
        # the regular pass finishing and the knockdowns scan starting.
        test_combat_takes) ;;
        # Shallow water advances private grids by a fixed number of
        # steps. Its wall time is informational. In run 52106996063
        # on macos-3 balance released the slot just before these
        # 34 s of simulation, followed later by an 80 s heap scan.
        test_shallow) ;;
        test_stream)
            # The drive writes its own world, textures and round-trip files
            # under build/. Never let the two processes share those files.
            mkdir -p "$leak_dir/stream/build" || return 0
            ;;
        test_gpu_sky|test_gpu_upscale|test_gpu_ssao)
            # Golden generation writes shared fixtures. During normal CI
            # Aether's os.temp_dir() respects TMPDIR for GLSL and SPIR-V.
            [ -z "${AE3D_GPU_WRITE_GOLDEN+x}" ] || return 0
            mkdir "$leak_dir/$1" || return 0
            ;;
        *) return 0 ;;
    esac
    # Reuse the slot only once the previous sweep has exited. The final
    # ordered pass still judges its report, including failures.
    if [ -n "$early_leak_pid" ]; then
        wait "$early_leak_pid" || true
        finished_early_leaks="$finished_early_leaks $early_leak_name"
    fi
    early_leak_name=$1
    (
        case "$1" in test_gpu_*) export TMPDIR="$leak_dir/$1" ;; esac
        if [ "$1" = test_stream ]; then
            executable="$PWD/build/$1"
            cd "$leak_dir/stream" || exit 1
            leak_one "$1" "$executable"
        else
            leak_one "$1"
        fi
    ) &
    early_leak_pid=$!
}

# One run for both verdicts. A headless Mac ran every suite by itself and
# then again under leaks, the same checks twice: on run 52501763699 the
# four legs spent 219 to 330 s on the first after their last build, one
# suite at a time. leaks hands on what the suite prints, so a suite that
# says all its checks passed and exits, which is when leaks writes its
# report, has passed. Anything else is run by itself and judged as before
# (judge_one_run). What is lost is a bad exit status after that line; the
# Linux and Windows legs still read it.
owed_verdicts=""
one_run_passed=0
one_run_again=0
one_run_here() {   # whether this job judges suites by one run at all
    [ "${AE3D_CI_ONE_RUN:-1}" = 1 ] && [ "$TIER" = leaks ] && [ "${AE3D_CI_GPU:-1}" = 0 ] && [ -n "${leak_dir:-}" ]
}

held_to_a_clock() {   # held_to_a_clock <source>
    case "$1" in
        */test_horde_scale.ae|*/test_engine_voice.ae|*_cost.ae|*_time.ae) return 0 ;;
    esac
    # Each source is already local. Bash can match the same expression
    # without starting a grep for every candidate in the macOS leak pass.
    local body clock='platform[.]time[(]|monotonic[(]|os[.]time[(]|clock_ns[(]|tests[.]lib[.]pace'
    body=$(<"$1") || return 1
    [[ $body =~ $clock ]]
}

# A suite held to a clock is run by itself, and once the scans are over
# (run_clocked_suites). With every other suite gone to the scans, they came
# one after another while the compilers and the first scans still ran: on run
# 52517331246 test_heightfield read one stepping at 104 and at 523 ms, and
# test_motion_cost, test_heightfield and test_net_udp failed on their times.
clocked_suites=""
quiet=""
wait_for_quiet() {   # wait_for_quiet <source>: whether it was put off
    [ -z "$quiet" ] && one_run_here && held_to_a_clock "$1" || return 1
    clocked_suites="$clocked_suites $1"
}

run_clocked_suites() {
    local source
    quiet=1
    for source in $clocked_suites; do run_built_suite "$source"; done
    quiet=""
    clocked_suites=""
}

one_run() {   # one_run <source>: whether the run under leaks is its only one
    # During replay we already know the suite needs a run of its own.
    [ -z "$quiet" ] || return 1
    one_run_here || return 1
    held_to_a_clock "$1" && return 1
    case "$1" in
        # Leaving files another job reads.
        */test_stream.ae|*/test_determinism.ae|*/test_net_anim.ae) return 1 ;;
    esac
    # OpenGL is run apart, reported and not gating.
    if [ "${CI_GL:-}" = report ] && touches_gl "$1"; then return 1; fi
    return 0
}

# Suite `name` built and ready: scanned now where the builds still run (this
# shell is the one that runs suites then), by the early worker where it takes
# it, and by the pool after.
scan_once() {   # scan_once <name>
    start_early_leak "$1"
    if [ "$early_leak_name" != "$1" ] && [ -n "${build_pid:-}" ] && [ ! -s "$BUILD_DIR/pool-time" ]; then
        leak_one "$1" || true
        finished_early_leaks="$finished_early_leaks $1"
        judge_one_run "$1"
        return
    fi
    owed_verdicts="$owed_verdicts $1"
}

# The first timing of these suites is the leak scan itself. Find the
# costly ones in one pass over the pending sources, in argument order.
seed_leak_times() {   # seed_leak_times [name...]
    [ "$#" -gt 0 ] || return 0
    local name
    local -a sources
    for name in "$@"; do sources+=("tests/$name.ae"); done
    for name in $(grep -lE '^// ci: ((engine|consumer)-)?optimised' "${sources[@]}"); do
        name=${name#tests/}
        suite_times="${suite_times:-}"$'\n'"60 ${name%.ae}"
    done
}

judge_one_run() {   # judge_one_run <name>
    local printed=""
    if [ -f "$leak_dir/$1.out" ]; then printed="$(<"$leak_dir/$1.out")"; fi
    if [[ "$printed" == *"all checks passed"* && "$printed" == *" total leaked bytes"* ]]; then
        one_run_passed=$((one_run_passed + 1))
        pass "$1"
        suite_notes "$printed"
        return
    fi
    one_run_again=$((one_run_again + 1))
    run_suite "$1" both
    suite_notes "$output"
}

judge_owed_runs() {
    local name
    for name in $owed_verdicts; do judge_one_run "$name"; done
    owed_verdicts=""
    [ $((one_run_passed + one_run_again)) -gt 0 ] || return 0
    printf '        %d suites judged by their one run under leaks, %d run again by themselves\n' "$one_run_passed" "$one_run_again"
}

run_leak_pool() {
    local remaining="" target
    for target in "$@"; do
        case " $finished_early_leaks $early_leak_name " in *" $target "*) continue ;; esac
        remaining="$remaining $target"
    done
    if [ -z "$early_leak_pid" ]; then
        if [ -n "$remaining" ]; then in_pool leak_one $remaining; fi
        return
    fi
    if kill -0 "$early_leak_pid" 2>/dev/null; then
        # Queue the active sweep first. Once it exits, xargs assigns its
        # slot the next pending test instead of losing a worker for the
        # rest of the pool. Only this shell can wait for both children.
        local pool_pid
        (
            export AE3D_ACTIVE_SWEEP="$early_leak_name" AE3D_SWEEP_PID="$early_leak_pid"
            in_pool leak_one "$early_leak_name" $remaining
        ) &
        pool_pid=$!
        wait "$early_leak_pid" || true
        wait "$pool_pid"
    else
        wait "$early_leak_pid" || true
        in_pool leak_one $remaining
    fi
}
