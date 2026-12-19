# Sourced by ci.sh so the suite counters stay in the parent shell.
# On the headless macOS tier the ordinary suite pass used to wait for
# every executable (1,677 s of builds, then 259 s of runs on macos-5,
# run 49954678274). Run ready suites without waiting for an earlier slow build. Keep a single
# foreground runner, and leave timing-sensitive suites until the pool drains.
# The isolated knockdown sweep can start its leak worker during its ordinary run.
build_pid=""
run_order="$SUITES"
deferred=""
isolated=""
if [ "$TIER" = leaks ] && [ "${AE3D_CI_GPU:-1}" = 0 ] && [ "$JOBS" -gt 1 ]; then
    prepare_builds
    pool_started=$SECONDS
    (
        in_pool build_one $SUITES_BUILT
        echo "$((SECONDS - pool_started))" >"$BUILD_DIR/pool-time"
    ) &
    build_pid=$!
    run_order=""
    # CPU-heavy engine suites contend with three compiler processes on
    # the hosted Macs. test_balance alone went from 91 to 292 seconds
    # under contention. Defer these as well as explicit clock users.
    # Ten short, simulated-time physics checks cost 26/27/28 s after
    # compilation on the Intel shards (50427941432). Let them use the
    # ready queue, but keep a clock reader deferred even if it is listed.
    # In run 50495838535, settle and the two walk_round suites ran for
    # 66 s after the Mac compiler pool drained. These also use fixed steps.
    clocks="$(grep -lE 'platform[.]time[(]|monotonic[(]|os[.]time[(]|clock_ns[(]' $SUITES_BUILT </dev/null || true)"
    # Limit this extra safeguard to the named simulations. Other suites
    # use monotonic time for diagnostics during the build, not assertions.
    monotonic="$(grep -lE 'now_monotonic_ns[(]' $SUITES_BUILT </dev/null || true)"
    heavy="$(grep -lE '^// ci: ((engine|consumer)-)?optimised' $SUITES_BUILT </dev/null || true)"
    for suite in $SUITES_BUILT; do
        case "$suite" in
            # The entity and engine voice budgets measure elapsed time. Run
            # both after compilation and before starting any heap scan.
            */test_horde_scale.ae|*/test_engine_voice.ae) isolated="$isolated $suite" ;;
            # Start the long leak sweep as soon as the compiler pool
            # drains. On job 155078973662 it began 70 s later and was
            # the last worker running for another seven minutes.
            */test_knockdowns.ae) deferred="$suite $deferred" ;;
            *_cost.ae|*_time.ae|*/test_stream.ae) deferred="$deferred $suite" ;;
            *)
                case " ${clocks//$'\n'/ } " in
                    *" $suite "*) deferred="$deferred $suite"; continue ;;
                esac
                case "$suite" in
                    */test_car_over_body.ae|*/test_crawl.ae|*/test_deaths.ae|*/test_falls.ae|\
                    */test_feet_edges.ae|*/test_get_up_pair.ae|*/test_jump.ae|*/test_ledges.ae|\
                    */test_character_walls.ae|*/test_fall_heap.ae|\
                    */test_settle.ae|*/test_walk_round_body.ae|*/test_walk_round_car.ae|\
                    */test_struck_walker.ae|*/test_limp_stance.ae|*/test_trip_kerb_character.ae|*/test_writhe.ae)
                        case " ${monotonic//$'\n'/ } " in
                            *" $suite "*) deferred="$deferred $suite" ;;
                            *) run_order="$run_order $suite" ;;
                        esac
                        continue ;;
                esac
                case " ${heavy//$'\n'/ } " in
                    *" $suite "*) deferred="$deferred $suite" ;;
                    *) run_order="$run_order $suite" ;;
                esac ;;
        esac
    done
else
    build_together $SUITES_BUILT
fi
: >"$BUILD_DIR/runs"
# A large source build can occupy the first worker for minutes after
# other suites are ready. Scan in queue order, carrying only unfinished
# targets forward. The foreground runner remains the sole writer of results.
while [ -n "$build_pid" ] && [ -n "$run_order" ] && kill -0 "$build_pid" 2>/dev/null; do
    pending_builds=""
    ran_ready=0
    for source in $run_order; do
        target=${source##*/}
        if [ -s "$BUILD_DIR/${target%.ae}.status" ]; then
            run_built_suite "$source"
            ran_ready=1
        else
            pending_builds="$pending_builds $source"
        fi
    done
    run_order="$pending_builds"
    if [ "$ran_ready" = 0 ]; then sleep 1; fi
done
# Include missing statuses after the pool exits so built_ok reports the
# worker failure. This also handles tiers that compile before running.
for source in $run_order; do run_built_suite "$source"; done
if [ -n "$build_pid" ]; then
    wait "$build_pid" || fail "suite build pool"
    if [ -s "$BUILD_DIR/pool-time" ]; then build_costs "$(cat "$BUILD_DIR/pool-time")"; fi
fi
engine_library_said
unset SUITE_CFLAGS AE3D_CI_LIB_DIR
for source in $isolated; do run_built_suite "$source"; done
isolated=""
for source in $deferred; do run_built_suite "$source"; done
