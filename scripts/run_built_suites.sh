# Sourced by ci.sh so the suite counters stay in the parent shell.
# On the headless macOS tier the ordinary suite pass used to wait for
# every executable (1,677 s of builds, then 259 s of runs on macos-5,
# run 49954678274). Consume completed builds in queue order. Keep a single
# foreground runner, and leave timing-sensitive suites until the pool drains.
# The leak pass still runs separately, after all ordinary results are in.
build_pid=""
run_order="$SUITES"
deferred=""
if [ "$TIER" = leaks ] && [ "${AE3D_CI_GPU:-1}" = 0 ] && [ "$JOBS" -gt 1 ]; then
    prepare_builds
    pool_started=$SECONDS
    (
        in_pool build_one $SUITES_BUILT
        echo "$((SECONDS - pool_started))" >"$BUILD_DIR/pool-time"
    ) &
    build_pid=$!
    run_order=""
    for suite in $SUITES_BUILT; do
        case "$suite" in
            *_cost.ae|*_time.ae|*/test_stream.ae) deferred="$deferred $suite" ;;
            *)
                # Some suites time their engine calls directly even though
                # the harness needs no optimization (test_engine_voice).
                if grep -qE '^// ci: optimised|platform[.]time[(]|monotonic[(]|os[.]time[(]' "$suite"; then
                    deferred="$deferred $suite"
                else
                    run_order="$run_order $suite"
                fi ;;
        esac
    done
else
    build_together $SUITES_BUILT
fi
: >"$BUILD_DIR/runs"
for source in $run_order; do
    target=${source##*/}
    # build_one writes a one-line status only after closing its log. A
    # worker that dies without a status must fail the suite, never hang it.
    while [ -n "$build_pid" ] && [ ! -s "$BUILD_DIR/${target%.ae}.status" ] && kill -0 "$build_pid" 2>/dev/null; do
        sleep 1
    done
    run_built_suite "$source"
done
if [ -n "$build_pid" ]; then
    wait "$build_pid" || fail "suite build pool"
    if [ -s "$BUILD_DIR/pool-time" ]; then build_costs "$(cat "$BUILD_DIR/pool-time")"; fi
fi
engine_library_said
unset SUITE_CFLAGS AE3D_CI_LIB_DIR
for source in $deferred; do run_built_suite "$source"; done
