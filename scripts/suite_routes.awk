# One record per suite, including empty sources. Source-only dependencies
# take priority over timing flags. 1 optimizes the source fallback, 2 also
# optimizes the consumer when its own code is timed across the library ABI.
BEGIN {
    for (i = 1; i < ARGC; i++) {
        path = ARGV[i]
        route = "library"
        optimise = 0
        shaderlib = 0
        shader_types = 0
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
                if (line ~ /^import ae3d[.]shaderlib([ \t]|$)/) shaderlib = 1
                sub(/(\/\/|").*/, "", line)
                if (line ~ /:[ \t]*(vec[234]|mat[34])([^[:alnum:]_]|$)/ ||
                    line ~ /(^|[^[:alnum:]_])quote[ \t]*[|{]/) shader_types = 1
            }
        }
        if (status < 0) exit 1
        close(path)
        if (route == "library" && shaderlib && shader_types) route = "shader-source"
        print path, route, optimise
    }
    exit
}
