# Sourced by ci.sh after the parallel leak workers have exited. A
# missing summary can mean leaks never attached. Never rerun a reported
# leak, even if its process returned nonzero or the report is truncated.
read_leak_report() {
    local name=$1 file="$leak_dir/$1.out"
    output=""
    if [ -f "$file" ]; then output="$(cat "$file")"; fi
    case "$output" in
        *" total leaked bytes"*|*"ROOT LEAK"*) ;;
        *)
            printf '        leaks missing summary for %s, retrying alone\n' "$name"
            if [ -f "$file" ]; then
                tail -n 6 "$file" | sed 's/^/        /'
                mv "$file" "$file.first" || return 1
            fi
            leak_one "$name" || true
            if [ ! -f "$file" ]; then return 1; fi
            output="$(cat "$file")"
            ;;
    esac
    report="$(printf '%s' "$output" | grep -Eo '[0-9]+ leaks? for [0-9]+ total leaked bytes' | tail -1)"
    [ -n "$report" ]
}
