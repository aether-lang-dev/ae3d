# One record per suite, including empty sources. Source-only dependencies
# take priority over timing flags. 1 optimizes the source fallback, 2 also
# optimizes the consumer when its own code is timed across the library ABI.
# A suite can also import a local shader fixture. Inspect each directly
# imported helper once, including on shards with several users of a fixture.
function needs_shader_source(line) {
    return line ~ /:[ \t]*(vec[234]|mat[34])([^[:alnum:]_]|$)/ || line ~ /(^|[^[:alnum:]_])quote[ \t]*[|{]/
}
# v0.1039.0 still leaves out the two lit helpers with vec4[32] inputs.
# Match only their selective imports. Other quoted shader calls work.
# v0.1055.0's library has them: its build leaves no function out.
function omitted_lit(line) {
    return line ~ /^import ae3d[.]shaders[.]lit[ \t]+[(]([^)]*[, \t])?pushed_lean(_at)?[, \t)]/
}
function shader_fixture(name,    file, source, imports, typed) {
    if (name in fixtures) return fixtures[name]
    file = name
    gsub(/[.]/, "/", file)
    file = file "/module.ae"
    while ((getline source < file) > 0) {
        sub(/\r$/, "", source)
        if (compiler_ref == "v0.1039.0") {
            if (omitted_lit(source)) { imports = typed = 1; break }
            continue
        }
        if (source ~ /^import ae3d[.]shaderlib([ \t]|$)/) imports = 1
        gsub(/"([^"\\]|\\.)*"/, "", source)
        sub(/\/\/.*/, "", source)
        if (needs_shader_source(source)) typed = 1
        if (imports && typed) break
    }
    close(file)
    fixtures[name] = imports && typed
    return fixtures[name]
}

BEGIN {
    for (i = 1; i < ARGC; i++) {
        path = ARGV[i]
        route = "library"
        optimise = 0
        shaderlib = 0
        shader_types = 0
        lit = 0
        fixture = 0
        tuple_call = 0
        for (mod in modules) delete modules[mod]
        while ((status = getline line < path) > 0) {
            if (line ~ /^\/\/ ci: (engine-)?optimised/) optimise = 1
            if (line ~ /^\/\/ ci: consumer-optimised/) optimise = 2
            if (line ~ /^\/\/ ci: optimised/ && route == "library") route = "optimised"
            if (line ~ /build\/scripts|script_open/ && route != "dependency") route = "script"
            # libae3d does not export the vendored ae2d or vg modules.
            # Start consumers alongside the library instead of waiting for
            # unresolved imports and then rebuilding them from source.
            if (line ~ /^import[[:space:]]+(contrib|ae2d|vg)([.]|[[:space:]]|$)/) route = "dependency"
            if (compiler_ref == "v0.1039.0") {
                if (omitted_lit(line)) lit = 1
                if (line ~ /^import (tests|examples)[.]lib[.][[:alnum:]_]+([ \t\r]|$)/) {
                    split(line, fields)
                    if (shader_fixture(fields[2])) fixture = 1
                }
            }
            # Aether #4101 and #4102. A shaderlib import alone works.
            # Direct vector annotations and trailing shader quotes need
            # source definitions on this compiler. Re-probe on upgrade.
            if (compiler_ref == "v0.993.0") {
                sub(/\r$/, "", line)
                # Aether #4100. A direct tuple result from an engine
                # module has no library alias. Start these builds with
                # the source pool instead of waiting for libae3d. Keep
                # the diagnostic scan for other omitted exports.
                if (line ~ /^import ae3d[.][[:alnum:]_]+[ \t]*$/) {
                    split(line, fields)
                    modules[substr(fields[2], 6)] = 1
                }
                if (!tuple_call && line ~ /^[ \t]*[[:alnum:]_]+[ \t]*,/) {
                    call = line
                    if (sub(/^[ \t]*[[:alnum:]_]+([ \t]*,[ \t]*[[:alnum:]_]+)+[ \t]*=[ \t]*/, "", call) &&
                        call ~ /^[[:alnum:]_]+[.][[:alnum:]_]+[ \t]*[(]/) {
                        split(call, fields, /[.]/)
                        if (fields[1] in modules) tuple_call = 1
                    }
                }
                if (line ~ /^import tests[.]lib[.][[:alnum:]_]+([ \t]|$)/) {
                    split(line, fields)
                    if (shader_fixture(fields[2])) fixture = 1
                }
                # Aether #4107. The generated import for the long lit
                # signatures truncates the reflections and ddgi_state types.
                if (line ~ /^import ae3d[.]shaders[.]lit([ \t]|$)/) lit = 1
                if (line ~ /^import ae3d[.]shaderlib([ \t]|$)/) shaderlib = 1
                # A string argument may precede the quote block. Check
                # only candidates and keep code after closing quotes.
                if (!shader_types && needs_shader_source(line)) {
                    gsub(/"([^"\\]|\\.)*"/, "", line)
                    sub(/\/\/.*/, "", line)
                    if (needs_shader_source(line)) shader_types = 1
                }
            }
        }
        if (status < 0) exit 1
        close(path)
        if (route == "library" && (lit || fixture || (shaderlib && shader_types))) route = "shader-source"
        if (route == "library" && tuple_call) route = "tuple-source"
        # Keep the shipping inline build for the Mac frame budget. The
        # shared build exceeded it even without concurrent builds or leaks
        # on the Intel runner (155531075739).
        if (host == "Darwin" && path == "tests/test_horde_scale.ae" && route == "library") {
            route = "optimised"
            optimise = 1
        }
        # Benchmark smoke builds use an optimised consumer and optimised
        # standalone fallback. The ABI exclusions above still apply.
        if (path ~ /^benchmarks\//) optimise = 2
        # An example or a tool marked optimised builds a world as it starts:
        # its own code is optimised, over an engine that always is there.
        if (path ~ /^(examples|tools)\//) {
            if (route == "optimised") route = "library"
            if (optimise) optimise = 2
        }
        print path, route, optimise
    }
    exit
}
