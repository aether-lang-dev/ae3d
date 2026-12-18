# Aether lists exports omitted from the compiled package (aether#4100).
# Read the current build's diagnostics, including on a cached library.
# Unrecognised diagnostics leave the usual compile and fallback intact.
FILENAME == ARGV[1] {
    if (/^warning: function '[[:alnum:]_]+' (returns a tuple|has a parameter type that isn't representable in the --emit=lib ABI)/) {
        split($0, fields, "'")
        omitted[fields[2]] = 1
    }
    next
}
FNR == 1 {
    for (name in imports) delete imports[name]
    reported = 0
}
reported { next }
/^import ae3d[.][[:alnum:]_]+[[:space:]]*$/ {
    split($2, path, /[.]/)
    imports[path[2]] = 1
    next
}
{
    sub(/\r$/, "")
    gsub(/"([^"\\]|\\.)*"/, "", $0)
    sub(/\/\/.*/, "")
    while (match($0, /[[:alnum:]_]+[.][[:alnum:]_]+[[:space:]]*[(]/)) {
        call = substr($0, RSTART, RLENGTH)
        $0 = substr($0, RSTART + RLENGTH)
        sub(/[[:space:]]*[(]$/, "", call)
        split(call, parts, /[.]/)
        if (parts[1] in imports && (parts[1] "_" parts[2]) in omitted) {
            printf " %s ", FILENAME
            reported = 1
            next
        }
    }
}
