leak_one() {   # leak_one <name>
    # A timeout can truncate the entire pool before ordered reporting.
    # Keep worker progress separate from the heap report we parse below.
    local started=$SECONDS rc=0
    printf '        leaks start %s\n' "$1"
    AE3D_BACKENDS="$LEAK_BACKENDS" MallocStackLogging=1 bounded "$RUN_LIMIT" leaks --atExit -- "./build/$1" >"$leak_dir/$1.out" 2>&1 || rc=$?
    printf '        leaks end %s in %d s (exit %d)\n' "$1" "$((SECONDS - started))" "$rc"
    return "$rc"
}

# Only the headless knockdown sweep opts in. It reads fixtures, uses no
# shared output files or ports and gates on simulated time. On macos-4
# (50229091230) its regular run took 422 s, then its leak run took 717 s.
# Keep the complete sweep in each process, including the determinism check.
early_leak_pid=""
early_leak_name=""
start_early_leak() {
    [ "$TIER" = leaks ] && [ "$JOBS" -gt 1 ] && [ "${AE3D_CI_GPU:-1}" = 0 ] || return 0
    [ -n "${leak_dir:-}" ] && [ -z "$early_leak_pid" ] && [ "$1" = test_knockdowns ] || return 0
    early_leak_name=$1
    leak_one "$1" &
    early_leak_pid=$!
}

run_leak_pool() {
    local remaining="" target
    if [ -z "$early_leak_pid" ]; then
        in_pool leak_one "$@"
        return
    fi
    for target in "$@"; do
        if [ "$target" != "$early_leak_name" ]; then remaining="$remaining $target"; fi
    done
    # Reserve one worker until the early sweep is joined. Every report,
    # including an incomplete one, goes through the same ordered reader.
    JOBS=$((JOBS - 1)) in_pool leak_one $remaining
    wait "$early_leak_pid" || true
}
