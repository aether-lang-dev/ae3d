# One record per suite, including empty sources. Source-only dependencies
# take priority over timing flags. 1 optimizes the source fallback, 2 also
# optimizes the consumer when its own code is timed across the library ABI.
# A suite can also import a local shader fixture. Inspect each directly
# imported helper once, including on shards with several users of a fixture.
function shader_fixture(name,    file, source, imports, quoted) {
    if (name in fixtures) return fixtures[name]
    file = name
    gsub(/[.]/, "/", file)
    file = file "/module.ae"
    while ((getline source < file) > 0) {
        sub(/\r$/, "", source)
        if (source ~ /^import ae3d[.]shaderlib([ \t]|$)/) imports = 1
        gsub(/"([^"\\]|\\.)*"/, "", source)
        sub(/\/\/.*/, "", source)
        if (source ~ /(^|[^[:alnum:]_])quote[ \t]*[|{]/) quoted = 1
        if (imports && quoted) break
    }
    close(file)
    fixtures[name] = imports && quoted
    return fixtures[name]
}

BEGIN {
    for (i = 1; i < ARGC; i++) {
        path = ARGV[i]
        route = "library"
        optimise = 0
        shaderlib = 0
        shader_types = 0
        fixture = 0
        while ((status = getline line < path) > 0) {
            if (line ~ /^\/\/ ci: (engine-)?optimised/) optimise = 1
            if (line ~ /^\/\/ ci: consumer-optimised/) optimise = 2
            if (line ~ /^\/\/ ci: optimised/ && route == "library") route = "optimised"
            if (line ~ /build\/scripts|script_open/ && route != "dependency") route = "script"
            if (line ~ /^import (aephysics|contrib)\./) route = "dependency"
            # Aether #4101 and #4102. A shaderlib import alone works.
            # Direct vector annotations and trailing shader quotes need
            # source definitions on this compiler. Re-probe on upgrade.
            if (compiler_ref == "v0.993.0") {
                sub(/\r$/, "", line)
                if (line ~ /^import tests[.]lib[.][[:alnum:]_]+([ \t]|$)/) {
                    split(line, fields)
                    if (shader_fixture(fields[2])) fixture = 1
                }
                if (line ~ /^import ae3d[.]shaderlib([ \t]|$)/) shaderlib = 1
                sub(/(\/\/|").*/, "", line)
                if (line ~ /:[ \t]*(vec[234]|mat[34])([^[:alnum:]_]|$)/ ||
                    line ~ /(^|[^[:alnum:]_])quote[ \t]*[|{]/) shader_types = 1
            }
        }
        if (status < 0) exit 1
        close(path)
        if (route == "library" && (fixture || (shaderlib && shader_types))) route = "shader-source"
        print path, route, optimise
    }
    exit
}
