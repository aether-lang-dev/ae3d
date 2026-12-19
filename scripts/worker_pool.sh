# in_pool <function> <arg>...: the function once for each argument, JOBS at a
# time, the next starting the moment any one ends. They were started JOBS at a
# time and waited for JOBS at a time, so every batch took as long as its
# slowest member and the other cores sat idle until it was done: a whole-engine
# build of one suite is several times another's. xargs -P is the pool, since
# `wait -n` needs bash 4.3 and macOS ships 3.2; the function and what it
# reads are exported to the shells it starts.
in_pool() {
    pool_fn="$1"
    shift
    [ $# -gt 0 ] || return 0
    export -f "$pool_fn"
    printf '%s\n' "$@" | xargs -n 1 -P "$JOBS" "$BASH" -c "$pool_fn \"\$1\"" _ || true
}
