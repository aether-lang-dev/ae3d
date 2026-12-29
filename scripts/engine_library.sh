#!/usr/bin/env bash
# The engine as one library, for ci.sh's suites to link: what identifies it,
# and the package itself, built or taken from the cache.
#
#   scripts/engine_library.sh stamp     print the hash of what it is built from
#   scripts/engine_library.sh build     build it into $AE3D_AETHERC_CACHE/libae3d,
#                                       unless that holds this stamp's already
#
# ci.sh sources this file. The workflow runs it before ci.sh on the Macs,
# whose two legs of one architecture link the same library: the first to
# get a runner builds it and stores it under its stamp at once, and the
# other, which waits for its runner some ten to forty minutes longer,
# restores it (#1682).

# The library from the last run, while nothing it is built from has changed:
# kept under AE3D_AETHERC_CACHE (the workflow restores and saves that
# directory with the compile cache), with a stamp that hashes every file
# under src/, deps/aephysics and deps/ae2d plus the native platform sources and DLSS
# stub used by ae build, path and content, the ae and aetherc it was
# built by, and how. Built anew on every shard of every run, it was the
# longest thing in a warm linux-3's build step: 361 s, where the 48 suites
# that stayed on build.sh took 424 s from their own cache. A run whose change
# touches the engine builds it once again, and stores it for the next.
# Both packages, ae3d and aephysics, exported from the one library (Aether
# 0.1005's several packages in one library): a suite that imports
# aephysics.* itself resolves it to the library's copy, the one the engine's
# world runs on, and builds against it like any other. Built from source
# instead (one copy of aephysics in the library, another in the suite), the
# 17 suites that import aephysics compiled the whole engine again on every
# runner: about 7 min each on a macOS leg (#1682).
# deps/ae2d is compiled in, for ae3d.scene2d, and not exported: --package wants
# <package>/<module>/module.ae and ae2d's modules are ae2d/<module>.ae. A suite
# that imports ae2d.* itself is built from source (test_scene2d).
# Its C compiled as four units at the same time (aether#4174): one compiler
# over the one file kept one core, and was most of the build. Linux and macOS
# only, where this library is built: MinGW's emulated thread-locals do not
# assemble in units (Aether 0.1023).
LIB_BUILD_ARGS="--emit=lib --package ae3d,aephysics --shared-runtime --with=fs,net,os,extern --lib src --units=4"
engine_library_stamp() {
    if command -v sha256sum >/dev/null 2>&1; then lib_sum="sha256sum"; else lib_sum="shasum -a 256"; fi
    {
        $lib_sum "$(command -v ae)" "$(command -v aetherc)" | cut -d' ' -f1 || return 1
        echo "$LIB_BUILD_ARGS"
        # The package carries the linker's rpath as well as the compiled
        # engine. A different dependency prefix needs a fresh library.
        if [ -n "${AETHER_CFLAGS_EXTRA:-}${AETHER_LDFLAGS_EXTRA:-}" ]; then
            printf '%s\n' "${AETHER_CFLAGS_EXTRA:-}" "${AETHER_LDFLAGS_EXTRA:-}"
        fi
        find src deps/aephysics deps/ae2d native/platform native/dlss/stub.c native/dlss/streamline.h \
            -type f ! -path '*/.git/*' ! -name .git | LC_ALL=C sort |
            tr '\n' '\0' | xargs -0 $lib_sum
    } | $lib_sum | cut -d' ' -f1
}

# Leaves the library and its build log in <dir>, and sets lib_from to
# `built` or `cached`. Fails when it does not build; the log says why.
# `ae build -v`'s own lines ([cmd], [cache], [toolchain]) kept out of the
# build's log, each command in <dir>/build.steps with the second it began:
# how the build's time divides between aetherc and the C compiler
# (aether#4174).
engine_library_steps() {   # engine_library_steps <dir>
    : >"$1/build.steps"
    steps_from=$SECONDS
    while IFS= read -r step_line || [ -n "$step_line" ]; do
        case "$step_line" in
            "[cmd]"*) printf '%s %.110s\n' "$((SECONDS - steps_from))" "$step_line" >>"$1/build.steps" ;;
            "[cache]"*|"[toolchain]"*) ;;
            *) printf '%s\n' "$step_line" ;;
        esac
    done >"$1/build.log"
}

engine_library_package() {   # engine_library_package <dir> <file name>
    lib_cache=""
    lib_from=built
    if [ -n "${AE3D_AETHERC_CACHE:-}" ]; then
        # A partial hash cannot identify a package. Skip both restore
        # and save if a dependency could not be read.
        if lib_stamp="$(engine_library_stamp)" && [ -n "$lib_stamp" ]; then
            lib_cache="$AE3D_AETHERC_CACHE/libae3d"
        else
            echo "libae3d cache disabled because a build input could not be hashed" >&2
        fi
        if [ -n "$lib_cache" ] && [ -f "$lib_cache/$2" ] && [ -f "$lib_cache/stamp" ] &&
           [ "$(cat "$lib_cache/stamp")" = "$lib_stamp" ] &&
           cp "$lib_cache/$2" "$1/$2" &&
           cp "$lib_cache/build.log" "$1/build.log"; then
            lib_from=cached
            return 0
        fi
    fi
    ae build $LIB_BUILD_ARGS -v -o "$1/$2" 2>&1 | engine_library_steps "$1"
    [ "${PIPESTATUS[0]}" -eq 0 ] || return 1
    if [ -n "$lib_cache" ]; then
        rm -rf "$lib_cache"
        mkdir -p "$lib_cache"
        cp "$1/$2" "$1/build.log" "$lib_cache/" &&
            printf '%s' "$lib_stamp" >"$lib_cache/stamp"
    fi
    return 0
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    set -uo pipefail
    cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
    case "${1:-}" in
        stamp) engine_library_stamp ;;
        build)
            if [ -z "${AE3D_AETHERC_CACHE:-}" ]; then
                echo "engine_library: AE3D_AETHERC_CACHE names no directory to build into" >&2
                exit 2
            fi
            case "$(uname -s)" in
                Darwin) lib_name=libae3d.dylib ;;
                *)      lib_name=libae3d.so ;;
            esac
            lib_work="$(mktemp -d)" || exit 1
            lib_started=$SECONDS
            if engine_library_package "$lib_work" "$lib_name"; then
                if [ -f "$lib_work/build.steps" ]; then
                    echo "each command and the second it began:"
                    sed 's/^/  /' "$lib_work/build.steps"
                fi
                echo "libae3d $lib_from in $((SECONDS - lib_started)) s"
                rm -rf "$lib_work"
            else
                echo "libae3d did not build ($((SECONDS - lib_started)) s):" >&2
                tail -40 "$lib_work/build.log" >&2
                rm -rf "$lib_work"
                exit 1
            fi ;;
        *) echo "usage: scripts/engine_library.sh stamp|build" >&2; exit 2 ;;
    esac
fi
