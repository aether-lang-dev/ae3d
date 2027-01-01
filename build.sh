#!/usr/bin/env bash
# Build an ae3d program.
#
#   ./build.sh examples/triangle.ae            -> build/triangle
#   ./build.sh examples/triangle.ae demo       -> build/demo
#   ./build.sh --natives                       -> the engine library only
#
# --natives builds the C half and stops. A script links the same engine library
# its host links, and it cannot be the first thing built if that library is not
# there yet.
#
# Module resolution is CWD-relative (src/ae3d/<module>/module.ae), so the
# compiler always runs from the repository root regardless of where the caller
# invoked this script from.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

NATIVES_ONLY=0
if [ "${1:-}" = "--natives" ]; then
    NATIVES_ONLY=1
    shift
    set -- "build.sh" ""
fi

SOURCE="${1:?usage: build.sh <source.ae> [output-name]}"
# Derive the name in the shell to save two basename calls per default
# build, including every suite in the macOS leak shards.
if [[ -n "${2:-}" || "$SOURCE" == *\\* ]]; then
    # MSYS basename also understands native Windows separators.
    NAME="$(basename "${2:-$(basename "$SOURCE" .ae)}")"
else
    NAME="${SOURCE##*/}"
    NAME="${NAME%.ae}"
fi
OUT="build/$NAME"
GEN="build/$NAME.c"
OBJ_DIR="build/obj"

mkdir -p build "$OBJ_DIR"

# `cc` first, then the names a Windows toolchain actually ships. MSYS2's
# mingw64 has a `cc`; WinLibs, which the Aether installer downloads onto a
# Windows box with no compiler, does not, so defaulting to `cc` alone failed
# before reaching the link with a message about the wrong thing.
if [ -n "${CC:-}" ]; then
    :
else
    for candidate in cc gcc clang; do
        if command -v "$candidate" >/dev/null 2>&1; then CC="$candidate"; break; fi
    done
fi
CC="${CC:-cc}"
if ! command -v "$CC" >/dev/null 2>&1; then
    echo "ae3d: no C compiler found (tried \$CC, cc, gcc, clang)" >&2
    exit 1
fi
AETHERC="${AETHERC:-aetherc}"
# A program run in front of every compile, as CMake's compiler launcher is:
# ccache on the runners (#511), which gives back an object at once when the
# C it is asked to compile is what it compiled before -- a suite whose
# imports a change did not touch generates the same C byte for byte.
LAUNCHER="${AE3D_CC_LAUNCHER:-}"
CFLAGS="${CFLAGS:--O2}"
# The program's own C, the one file a change to any module it imports makes
# anew: CI's suites build it unoptimised, where it is most of the compile and
# none of the tests' time (#511); the native layer and the runtime keep CFLAGS.
PROGRAM_CFLAGS="${AE3D_PROGRAM_CFLAGS:-$CFLAGS}"
WARN="-Wall -Wextra"

if ! command -v "$AETHERC" >/dev/null 2>&1; then
    echo "ae3d: '$AETHERC' not found; install the Aether toolchain first" >&2
    exit 1
fi

# Ask ae for the flags of the compiler this build uses. A toolchain's flags
# differ by compiler: GCC needs `--param relation-block-limit=0` against its
# miscompile of float comparisons beside a NaN (aether#3848), which clang would
# refuse. `--cc` names the compiler (Aether 0.940 on); an older ae, which has
# no `--cc`, is asked as before.
ae_cflags() {
    ae cflags "$@" --cc "$CC" 2>/dev/null || ae cflags "$@" 2>/dev/null || true
}
AETHER_CFLAGS="$(ae_cflags)"
AETHER_LIBS="$(ae_cflags --libs)"
if [ -z "$AETHER_CFLAGS" ]; then
    echo "ae3d: 'ae cflags' produced nothing; is the toolchain on PATH?" >&2
    exit 1
fi
# The compile half, whole. This used to keep only the flags starting with -I,
# and drop the rest on the floor. $GEN is Aether's generated C, and compiling
# it correctly is not only a question of finding headers -- the language's
# semantics are on that command line too. Aether's `int` wraps; C leaves signed
# overflow undefined; `-fwrapv` is what makes the two agree, and without it any
# wrapping generator is miscompiled from -O2 upward.
#
# That is what turned examples/black_hole.ae into a black window on Windows:
# GCC 15.2 folded the particle seeder's LCG down to a three-value cycle, so all
# 200,000 particles were seeded to the same point and the swarm rendered as one
# 1.3-pixel dot. macOS was fine only because Apple Clang does not make the same
# deduction -- the program was wrong on every platform.
#
# `ae cflags --cflags` carries -fwrapv once the toolchain fix (aether#1957) is
# released. Toolchains older than that do not, and ae3d still supports them, so
# name the flag here when the toolchain has not already supplied it.
AETHER_COMPILE_FLAGS="$(ae_cflags --cflags)"
if [ -z "$AETHER_COMPILE_FLAGS" ]; then
    AETHER_COMPILE_FLAGS="$(printf '%s\n' $AETHER_CFLAGS | grep -E '^-I' | tr '\n' ' ')"
fi
case " $AETHER_COMPILE_FLAGS " in
    *" -fwrapv "*) ;;
    *) AETHER_COMPILE_FLAGS="$AETHER_COMPILE_FLAGS -fwrapv" ;;
esac

# GLFW_CFLAGS and GLFW_LIBS in the environment win, the convention every
# autotools build follows. pkg-config is the right answer where there is one,
# but a Windows checkout outside MSYS2 has no pkg-config and a hand-built GLFW
# in a prefix of its own, and the fallback below -- a bare -lglfw with no
# include path -- cannot find it. Naming the flags is then the only way in, and
# not having one meant the build could not be done at all rather than done
# awkwardly.
. "$ROOT/scripts/native.sh"
ae3d_glfw_flags
ae3d_vulkan_flags
# No multiply and add fused into one rounding, anywhere: see ae3d_fp_flags.
FP_FLAGS="$(ae3d_fp_flags)"

. "$ROOT/scripts/platform.sh"
PLATFORM_LIBS="$(ae3d_platform_libs "$(uname -s)")"
PIC="$(ae3d_native_pic_flag)"

# The physics engine, aephysics, is a git submodule under deps/: Aether
# modules the compiler finds through AETHER_LIB_DIR below, plus its one C
# file (the threads' helpers Aether has not, and the contact solver's
# vector lanes), which is part of the engine's native library like any of
# ours. An empty deps/aephysics means the submodule was not fetched; say
# so rather than fail on a missing import.
AEPHYSICS="$ROOT/deps/aephysics"
if [ ! -f "$AEPHYSICS/aephysics/native/aephysics_native.c" ]; then
    echo "ae3d: deps/aephysics is empty; run: git submodule update --init" >&2
    exit 1
fi
# ae2d, the 2D scenes ae3d.scene2d lays over the frame, is Aether alone: a
# second submodule, found the same way.
AE2D="$ROOT/deps/ae2d"
if [ ! -f "$AE2D/ae2d/scene.ae" ]; then
    echo "ae3d: deps/ae2d is empty; run: git submodule update --init" >&2
    exit 1
fi
NATIVE_SOURCES="$(ae3d_native_sources "$OBJ_DIR" "$AEPHYSICS")"
# aephysics.native's @c_include header (the solver's inline helpers) is
# found beside the module, as `ae build` finds it: the generated C of any
# program that imports aephysics includes it.
AETHER_COMPILE_FLAGS="$AETHER_COMPILE_FLAGS -I$AEPHYSICS/aephysics/native"

# The Vulkan shaders are generated from the GLSL in src/ae3d/shaders and
# compiled into ae3d.vkspirv; an edit to the GLSL without the generator run
# after it leaves Vulkan on the previous shaders, which then fail parity in
# ways that look like real bugs. Said here, once, at every build, since
# CI's --check only says so after the push.
if [ -f src/ae3d/vkspirv/module.ae ] && [ src/ae3d/shaders/module.ae -nt src/ae3d/vkspirv/module.ae ]; then
    echo "build: src/ae3d/shaders/module.ae is newer than the generated Vulkan shaders; run ./build.sh tools/generate_shaders.ae && ./build/generate_shaders" >&2
fi

# Every header, not a list of three: a header changed recompiles every
# source that could include it.
newest_header=""
for header in native/*.h native/*/*.h; do
    if [ -z "$newest_header" ] || [ "$header" -nt "$newest_header" ]; then
        newest_header="$header"
    fi
done

for src in $NATIVE_SOURCES; do
    base="${src##*/}"
    obj="$OBJ_DIR/${base%.*}.o"
    extra="$(ae3d_native_extra_flags "$src")"
    compiler="$(ae3d_native_compiler "$CC" "$src")"
    if [ ! -f "$obj" ] || [ "$src" -nt "$obj" ] || [ "$newest_header" -nt "$obj" ]; then
        $LAUNCHER "$compiler" -c $CFLAGS $FP_FLAGS $WARN $PIC $extra $GLFW_CFLAGS $VULKAN_CFLAGS "$src" -o "$obj"
    fi
done

# The library links every object in the directory, so one left by a source
# that has since been renamed or removed would be linked twice or as a
# ghost: objects without a source go.
for obj in "$OBJ_DIR"/*.o; do
    [ -e "$obj" ] || continue
    keep=0
    for src in $NATIVE_SOURCES; do
        base="${src##*/}"
        [ "$obj" = "$OBJ_DIR/${base%.*}.o" ] && keep=1
    done
    # The library is linked again without it: no object being newer than the
    # library would otherwise leave the one it was in.
    [ "$keep" = 1 ] || rm -f "$obj" "$(ae3d_native_library)"
done

ae3d_native_build "$CC" "$OBJ_DIR" "$CFLAGS" "$GLFW_LIBS"
ae3d_runtime_build "$CC" "$AETHER_LIBS"

if [ "$NATIVES_ONLY" = 1 ]; then
    echo "built: $(ae3d_native_library)"
    exit 0
fi

# Two module trees: ae3d.* under src/ and aephysics.* in its submodule,
# the same two aether.toml gives `ae build` and `ae run` (src/ by the
# compiler's own rule, aephysics as a dependency patched to deps/). The
# examples' shared code (a black hole renderer is a tech demo, not an engine
# feature) is imported by its path from the root, examples.lib.blackhole,
# which needs no search path at all.
export AETHER_LIB_DIR="$ROOT/src:$AEPHYSICS:$AE2D"
# Where a build's time goes, on its last line: what CI's cost is made of
# (#511), and what a change to the compile is measured against. Whole
# seconds, since a build is several and bash 3.2 has no finer clock.
# Whether every path in the file is still not there.
still_absent() {
    while IFS= read -r path; do
        [ -e "$path" ] && return 1
    done < "$1"
    return 0
}

build_started=$SECONDS
# The program's C from the last build of it, while nothing aetherc read for
# it has changed (#511): aetherc compiles every module a program imports
# into it, and a CI build was mostly that, the same C again for every
# program a change did not reach. AE3D_AETHERC_CACHE names the directory;
# unset, aetherc always runs. An entry holds while each file the compiler
# read hashes the same, each path it looked for and did not find is still
# not there (its --emit-deps manifest), and the compiler, the source and the
# search path are the same.
if [ -n "${AE3D_AETHERC_CACHE:-}" ]; then
    if command -v sha256sum >/dev/null 2>&1; then SUM="sha256sum"; else SUM="shasum -a 256"; fi
    entry="$AE3D_AETHERC_CACHE/$NAME"
    stamp="$($SUM "$(command -v "$AETHERC")" | cut -d' ' -f1) $SOURCE $AETHER_LIB_DIR"
    if [ -f "$entry/stamp" ] && [ "$(cat "$entry/stamp")" = "$stamp" ] &&
       $SUM -c --status "$entry/read" 2>/dev/null && still_absent "$entry/absent"; then
        cp "$entry/gen.c" "$GEN"
        echo "aetherc: from the cache"
    else
        mkdir -p "$entry"
        rm -f "$entry/stamp"
        "$AETHERC" --emit-deps="$entry/deps" "$SOURCE" "$GEN"
        awk '$1 == "read" { print substr($0, 6) }' "$entry/deps" | tr '\n' '\0' | xargs -0 $SUM > "$entry/read"
        awk '$1 == "absent" { print substr($0, 8) }' "$entry/deps" > "$entry/absent"
        cp "$GEN" "$entry/gen.c"
        printf '%s' "$stamp" > "$entry/stamp"
    fi
else
    "$AETHERC" "$SOURCE" "$GEN"
fi
aetherc_seconds=$((SECONDS - build_started))
# C files a module compiles into the program with @source (contrib.vulkan's
# loader, which contrib.vulkan.vk calls through): aetherc names them at the
# top of what it generates, as `ae build` reads them. The engine's own are
# left to its library (ae3d_program_sources).
AETHER_SOURCES="$(ae3d_program_sources "$GEN" "$ROOT")"
# The directories its headers are in, as `ae build` reads them.
PROGRAM_INCLUDES="$(ae3d_program_includes "$GEN")"
# zlib is the engine's, and the engine is a library of its own that names it
# on its own link line. Naming it again here is not harmless: where the Aether
# toolchain is built against zlib its --libs already carries -lz, Apple's ld
# warns about a duplicate library, and ci.sh reads a warning in a build log as
# a failure. GLFW is named: the program's own Aether calls it (ae3d.platform).
#
# Compiled, each file to an object of its own, then linked: a compile is
# what a launcher can cache, and a command that compiles and links at once
# is one it cannot. The objects are the program's, under build/obj/<name>/,
# since several programs are built at once.
PROGRAM_OBJ_DIR="$OBJ_DIR/$NAME"
mkdir -p "$PROGRAM_OBJ_DIR"
PROGRAM_OBJECTS="$PROGRAM_OBJ_DIR/$NAME.o"
compile_started=$SECONDS
$LAUNCHER "$CC" -c $PROGRAM_CFLAGS $FP_FLAGS $VULKAN_CFLAGS $AETHER_COMPILE_FLAGS $PROGRAM_INCLUDES "$GEN" -o "$PROGRAM_OBJ_DIR/$NAME.o"
for src in $AETHER_SOURCES; do
    base="${src##*/}"
    obj="$PROGRAM_OBJ_DIR/${base%.*}.o"
    $LAUNCHER "$CC" -c $CFLAGS $FP_FLAGS $VULKAN_CFLAGS $AETHER_COMPILE_FLAGS $PROGRAM_INCLUDES "$src" -o "$obj"
    PROGRAM_OBJECTS="$PROGRAM_OBJECTS $obj"
done
cc_seconds=$((SECONDS - compile_started))
link_started=$SECONDS
"$CC" $CFLAGS $PROGRAM_OBJECTS $(ae3d_native_link_flags) $GLFW_LIBS $AETHER_COMPILE_FLAGS $(ae3d_runtime_link_flags "$AETHER_LIBS") $(ae3d_program_flags) $PLATFORM_LIBS -o "$OUT"

# MinGW gcc appends .exe to an output name that has no extension, so the file
# is not at the path this asked for. Name the one that exists.
if [ ! -f "$OUT" ] && [ -f "$OUT.exe" ]; then
    OUT="$OUT.exe"
fi

echo "built: $OUT (aetherc $aetherc_seconds s, cc $cc_seconds s, link $((SECONDS - link_started)) s)"
