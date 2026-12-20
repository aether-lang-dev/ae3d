# One record per suite, including empty sources. Source-only dependencies
# take priority over timing flags. 1 optimizes the source fallback, 2 also
# optimizes the consumer when its own code is timed across the library ABI.
# A suite can also import a local shader fixture. Inspect each directly
# imported helper once, including on shards with several users of a fixture.
function needs_shader_source(line) {
    return line ~ /:[ \t]*(vec[234]|mat[34])([^[:alnum:]_]|$)/ || line ~ /(^|[^[:alnum:]_])quote[ \t]*[|{]/
}
function shader_fixture(name,    file, source, imports, typed) {
    if (name in fixtures) return fixtures[name]
    file = name
    gsub(/[.]/, "/", file)
    file = file "/module.ae"
    while ((getline source < file) > 0) {
        sub(/\r$/, "", source)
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

# Aether #4138, on every compiler so far: a quote compiled in the suite
# that calls an engine @quotable function the library carries gets a plain
# call and no helper, so its tree is not the one the checked-in SPIR-V was
# made from (scene_mark in tests/lib/scenepass, against libae3d). Such a
# quote is built from source, where the hash check still runs. Engine
# shaders quoted inside the library are whole and stay on it.
# Re-probe when Aether closes #4138.
function quotes_engine_helper(file,    source, fields, parts, names, mods, inq, depth, opened, rest, c, k, n, list, hit, name) {
    if (file in quoting) return quoting[file]
    hit = 0
    inq = 0
    while ((getline source < file) > 0) {
        sub(/\r$/, "", source)
        gsub(/"([^"\\]|\\.)*"/, "\"\"", source)
        sub(/\/\/.*/, "", source)
        if (source ~ /^import ae3d[.](shaders[.][[:alnum:]_]+|batchmaterials|particlekernels)[ \t]*[(]/) {
            list = source
            sub(/^[^(]*[(]/, "", list)
            sub(/[)].*$/, "", list)
            n = split(list, fields, /[ \t]*,[ \t]*/)
            for (k = 1; k <= n; k++) {
                name = fields[k]
                gsub(/[ \t]/, "", name)
                if (name ~ /^[a-z_][[:alnum:]_]*$/) names[name] = 1
            }
            continue
        }
        if (source ~ /^import ae3d[.](shaders[.][[:alnum:]_]+|batchmaterials|particlekernels)[ \t]*$/) {
            split(source, fields)
            n = split(fields[2], parts, /[.]/)
            mods[parts[n]] = 1
            continue
        }
        rest = ""
        if (inq) {
            rest = source
        } else if (match(source, /(^|[^[:alnum:]_])quote[ \t]*[|{]/)) {
            rest = substr(source, RSTART + RLENGTH - 1)
            inq = 1
            depth = 0
            opened = 0
        }
        if (!inq) continue
        for (name in names) {
            if (rest ~ ("(^|[^[:alnum:]_.])" name "[ \t]*[(]")) hit = 1
        }
        for (name in mods) {
            if (rest ~ ("(^|[^[:alnum:]_.])" name "[.][a-z_][[:alnum:]_]*[ \t]*[(]")) hit = 1
        }
        if (hit) break
        n = length(rest)
        for (k = 1; k <= n; k++) {
            c = substr(rest, k, 1)
            if (c == "{") { depth++; opened = 1 }
            else if (c == "}") depth--
        }
        # `quote | x | -> expression` has no braces: one line.
        if ((opened && depth <= 0) || (!opened && rest ~ /[|][ \t]*->/)) inq = 0
    }
    close(file)
    quoting[file] = hit
    return hit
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
        local_count = 0
        for (mod in modules) delete modules[mod]
        while ((status = getline line < path) > 0) {
            if (line ~ /^\/\/ ci: (engine-)?optimised/) optimise = 1
            if (line ~ /^import (tests|examples)[.]lib[.][[:alnum:]_]+([ \t]|$)/) {
                split(line, fields)
                local_module = fields[2]
                gsub(/[.]/, "/", local_module)
                locals[++local_count] = local_module "/module.ae"
            }
            if (line ~ /^\/\/ ci: consumer-optimised/) optimise = 2
            if (line ~ /^\/\/ ci: optimised/ && route == "library") route = "optimised"
            if (line ~ /build\/scripts|script_open/ && route != "dependency") route = "script"
            if (line ~ /^import (aephysics|contrib)\./) route = "dependency"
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
        if (route == "library") {
            helper_quote = quotes_engine_helper(path)
            for (k = 1; !helper_quote && k <= local_count; k++) helper_quote = quotes_engine_helper(locals[k])
            if (helper_quote) route = "quotable-source"
        }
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
        print path, route, optimise
    }
    exit
}
