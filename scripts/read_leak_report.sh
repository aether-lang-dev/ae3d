# Sourced by ci.sh after the parallel leak workers have exited. A
# missing summary can mean leaks never attached. Never rerun a reported
# leak, even if its process returned nonzero or the report is truncated.
read_leak_report() {
    local name=$1 file="$leak_dir/$1.out"
    output=""
    if [ -f "$file" ]; then output="$(<"$file")"; fi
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
            output="$(<"$file")"
            ;;
    esac
    # One summary and no reported roots or cycles is the usual clean run.
    # There is no stack to attribute then. Match exactly what awk would
    # return, saving a process per such suite on macOS (including Bash 3.2).
    case "$output" in
        *"ROOT LEAK"*|*"ROOT CYCLE"*|*" total leaked bytes"*" total leaked bytes"*) ;;
        *)
            local summary='[0-9]+ leaks? for [0-9]+ total leaked bytes'
            if [[ $output =~ $summary ]]; then
                report=${BASH_REMATCH[0]}
                leak_roots=0
                leak_cycles=0
                return 0
            fi
            ;;
    esac
    # Each Mac suite needs the last complete summary, the number of
    # project roots and the number of cycle lines. Read all three in
    # the same pass, keeping the four-frame attribution rule in ci.sh.
    # The workers have exited. Read their file directly to avoid forking
    # a writer and copying every report through a pipe on the Mac shards.
    local verdict
    verdict="$(awk -v bin="$name" '
        index($0, " total leaked bytes") {
            line = $0
            while (match(line, /[0-9]+ leaks? for [0-9]+ total leaked bytes/)) {
                report = substr(line, RSTART, RLENGTH)
                line = substr(line, RSTART + RLENGTH)
            }
        }
        /ROOT CYCLE/   { cycles++ }
        /^STACK OF /   { inblock = (index($0, "ROOT LEAK") > 0); ours = 0; next }
        inblock && $1 ~ /^[0-9]+$/ && $1 + 0 <= 4 && index($0, bin) { ours = 1 }
        inblock && /^====/ { if (ours) n++; inblock = 0 }
        END { if (report != "") print n + 0, cycles + 0, report }
    ' "$file")" || return 1
    IFS=' ' read -r leak_roots leak_cycles report <<< "$verdict"
    [ -n "$report" ]
}
