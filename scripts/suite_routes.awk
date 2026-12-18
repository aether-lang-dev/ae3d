# One record per suite, including empty sources. Source-only dependencies
# take priority over timing flags. 1 optimizes the source fallback, 2 also
# optimizes the consumer when its own code is timed across the library ABI.
BEGIN {
    for (i = 1; i < ARGC; i++) {
        path = ARGV[i]
        route = "library"
        optimise = 0
        while ((status = getline line < path) > 0) {
            if (line ~ /^\/\/ ci: (engine-)?optimised/) optimise = 1
            if (line ~ /^\/\/ ci: consumer-optimised/) optimise = 2
            if (line ~ /^\/\/ ci: optimised/ && route == "library") route = "optimised"
            if (line ~ /build\/scripts|script_open/ && route != "dependency") route = "script"
            if (line ~ /^import (aephysics|contrib)\./) route = "dependency"
        }
        if (status < 0) exit 1
        close(path)
        print path, route, optimise
    }
    exit
}
