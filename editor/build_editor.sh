#!/usr/bin/env bash
# Build the ae3d editor: aether-ui for the chrome, ae3d for the viewport.
#
# aether-ui lives in its own repository. Point AETHER_UI_ROOT at a checkout, or
# leave it and a sibling ../aether-ui is used.
#
#   ./editor/build_editor.sh
#   ./build/ae3d_editor

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

UI_ROOT="${AETHER_UI_ROOT:-$ROOT/../aether-ui}"
SOURCE="${1:-editor/editor.ae}"
NAME="$(basename "${2:-ae3d_editor}")"
OUT="build/$NAME"
GEN="build/$NAME.c"
OBJ_DIR="build/obj"

if [ ! -f "$UI_ROOT/ui/module.ae" ]; then
    cat >&2 <<MSG
ae3d: aether-ui not found at $UI_ROOT

The editor's chrome is built with aether-ui, which lives in its own repository:

    git clone https://github.com/aether-lang-dev/aether-ui.git
    AETHER_UI_ROOT=/path/to/aether-ui ./editor/build_editor.sh

MSG
    exit 1
fi

mkdir -p build "$OBJ_DIR"

CC="${CC:-cc}"
# ccache on the runners, as for every other program (build.sh says why).
LAUNCHER="${AE3D_CC_LAUNCHER:-}"
CFLAGS="${CFLAGS:--O2}"
WARN="-Wall -Wextra"

# The flags of the compiler this build uses, as ../build.sh asks for them
# (`--cc`, Aether 0.940 on; an older ae is asked as before).
ae_cflags() {
    ae cflags "$@" --cc "$CC" 2>/dev/null || ae cflags "$@" 2>/dev/null || true
}
AETHER_CFLAGS="$(ae_cflags)"
AETHER_LIBS="$(ae_cflags --libs)"
if [ -z "$AETHER_CFLAGS" ]; then
    echo "ae3d: 'ae cflags' produced nothing; is the toolchain on PATH?" >&2
    exit 1
fi
# The compile half, whole, exactly as ../build.sh takes it and for the same
# reason: $GEN is Aether's generated C, and -fwrapv is what makes its `int`
# arithmetic wrap the way the language reference says it does. Filtering the
# toolchain flags down to -I drops it.
AETHER_COMPILE_FLAGS="$(ae_cflags --cflags)"
if [ -z "$AETHER_COMPILE_FLAGS" ]; then
    AETHER_COMPILE_FLAGS="$(printf '%s\n' $AETHER_CFLAGS | grep -E '^-I' | tr '\n' ' ')"
fi
case " $AETHER_COMPILE_FLAGS " in
    *" -fwrapv "*) ;;
    *) AETHER_COMPILE_FLAGS="$AETHER_COMPILE_FLAGS -fwrapv" ;;
esac

# The same GLFW as build.sh finds, from the same function: the two scripts
# disagreeing about how to find it is how one of them ends up unbuildable.
. "$ROOT/scripts/native.sh"
ae3d_glfw_flags
ae3d_vulkan_flags
# The same floating point as every other program (ae3d_fp_flags).
FP_FLAGS="$(ae3d_fp_flags)"

. "$ROOT/scripts/platform.sh"
PIC="$(ae3d_native_pic_flag)"

OS="$(uname -s)"
case "$OS" in
    Darwin)
        UI_SOURCES="$UI_ROOT/backend/aether_ui_macos.m $UI_ROOT/backend/aether_ui_test_server.c $UI_ROOT/backend/aether_ui_system_extras.c"
        UI_FLAGS="-fobjc-arc"
        PLATFORM_LIBS="-framework AppKit -framework Foundation -framework QuartzCore -framework CoreText -framework ImageIO -framework Cocoa -framework IOKit -framework CoreVideo -framework Metal -framework OpenGL"
        ;;
    Linux|FreeBSD)
        if ! pkg-config --exists gtk4 2>/dev/null; then
            echo "ae3d: GTK4 development libraries not found; aether-ui needs them on $OS" >&2
            exit 1
        fi
        UI_SOURCES="$UI_ROOT/backend/aether_ui_gtk4.c $UI_ROOT/backend/aether_ui_sni.c $UI_ROOT/backend/aether_ui_test_server.c $UI_ROOT/backend/aether_ui_system_extras.c"
        # The toolkit's backend calls GTK 4.10's deprecated entry points
        # (gtk_css_provider_load_from_data, the message dialog), which are
        # the toolkit's to move off, not the editor's; ci.sh fails this
        # build on any warning, and those are not warnings about the editor.
        # epoxy by name: the toolkit's GPU view calls GL from the GTK4
        # backend, and gtk4.pc names neither epoxy's headers nor its library.
        UI_FLAGS="$(pkg-config --cflags gtk4) $(pkg-config --cflags epoxy 2>/dev/null) -Wno-deprecated-declarations"
        PLATFORM_LIBS="$(pkg-config --libs gtk4) $(pkg-config --libs epoxy 2>/dev/null) -ldl -lm -lpthread"
        ;;
    MINGW*|MSYS*|CYGWIN*|Windows_NT)
        # aether-ui has had a Win32 backend for some time; this script did not
        # know about it, so the editor was unbuildable on Windows for want of a
        # case in a shell script rather than for want of any code.
        #
        # The library list is aether-ui's own (its build.sh, Windows branch),
        # not a guess: MinGW does not honour #pragma comment(lib), so the win32
        # backend documents what it needs at the top of the file and every
        # caller has to name it.
        UI_SOURCES="$UI_ROOT/backend/aether_ui_win32.c $UI_ROOT/backend/aether_ui_test_server.c $UI_ROOT/backend/aether_ui_system_extras.c"
        UI_FLAGS=""
        PLATFORM_LIBS="-luser32 -lgdi32 -lgdiplus -lmsimg32 -lcomctl32 -lcomdlg32 \
-lshell32 -lole32 -loleaut32 -luuid -loleacc -ldwmapi -luxtheme \
-lopengl32 -lws2_32 -lbcrypt -lm"
        ;;
    *)
        echo "ae3d: the editor has no build recipe for $OS yet" >&2
        exit 1
        ;;
esac

# The physics engine's one C file goes in as it does in build.sh: the
# engine's job pool is aephysics's scheduler, so every ae3d program
# links it.
AEPHYSICS="$ROOT/deps/aephysics"
if [ ! -f "$AEPHYSICS/aephysics/native/aephysics_native.c" ]; then
    echo "ae3d: deps/aephysics is empty; run: git submodule update --init" >&2
    exit 1
fi
NATIVE_SOURCES="$(ae3d_native_sources "$OBJ_DIR" "$AEPHYSICS")"
# aephysics.native's @c_include header, found beside the module, as in
# build.sh.
AETHER_COMPILE_FLAGS="$AETHER_COMPILE_FLAGS -I$AEPHYSICS/aephysics/native"

# Every header, not a list of three: the generated ones carry the shaders and
# the uniform offsets, so leaving them out linked the previous shaders.
newest_header=""
for header in native/*.h native/*/*.h; do
    if [ -z "$newest_header" ] || [ "$header" -nt "$newest_header" ]; then
        newest_header="$header"
    fi
done

for src in $NATIVE_SOURCES; do
    base="$(basename "$src")"
    obj="$OBJ_DIR/${base%.*}.o"
    extra="$(ae3d_native_extra_flags "$src")"
    compiler="$(ae3d_native_compiler "$CC" "$src")"
    if [ ! -f "$obj" ] || [ "$src" -nt "$obj" ] || [ "$newest_header" -nt "$obj" ]; then
        $LAUNCHER "$compiler" -c $CFLAGS $FP_FLAGS $WARN $PIC $extra $GLFW_CFLAGS $VULKAN_CFLAGS "$src" -o "$obj"
    fi
done

ae3d_native_build "$CC" "$OBJ_DIR" "$CFLAGS" "$GLFW_LIBS"
ae3d_runtime_build "$CC" "$AETHER_LIBS"

# Every module tree on the search path: ae3d.* out of src/, ui and vg.* out
# of the aether-ui checkout, aephysics.* out of its submodule.
# ae2d.* out of its own (deps/ae2d): the one copy the engine and aether-ui's
# vg both draw with.
export AETHER_LIB_DIR="$ROOT/src:$ROOT/editor/lib:$UI_ROOT:$AEPHYSICS:$ROOT/deps/ae2d"
build_started=$SECONDS
aetherc "$SOURCE" "$GEN"
aetherc_seconds=$((SECONDS - build_started))
# C files a module compiles into the program with @source (contrib.vulkan's
# loader, which ae3d.vkmeter's contrib.vulkan.vk calls through), as build.sh
# links them: the engine's own are left to its library.
AETHER_SOURCES="$(ae3d_program_sources "$GEN" "$ROOT")"
# The directories its headers are in, as build.sh reads them.
PROGRAM_INCLUDES="$(ae3d_program_includes "$GEN")"

# Each file compiled to an object of its own, then linked, as build.sh does:
# a compile is what a launcher can cache, and one command that compiled and
# linked at once could not be. The editor is the largest program there is,
# and its C was compiled again on every run whatever had changed.
PROGRAM_OBJ_DIR="$OBJ_DIR/$NAME"
mkdir -p "$PROGRAM_OBJ_DIR"
PROGRAM_OBJECTS=""
compile_started=$SECONDS
for src in "$GEN" $UI_SOURCES $AETHER_SOURCES; do
    base="$(basename "$src")"
    obj="$PROGRAM_OBJ_DIR/${base%.*}.o"
    $LAUNCHER "$CC" -c $CFLAGS $FP_FLAGS $VULKAN_CFLAGS $UI_FLAGS $AETHER_COMPILE_FLAGS $PROGRAM_INCLUDES "$src" -o "$obj"
    PROGRAM_OBJECTS="$PROGRAM_OBJECTS $obj"
done
cc_seconds=$((SECONDS - compile_started))

# zlib belongs to the engine, which is a library of its own and names it on its
# own link line; GLFW is named, since the engine's Aether calls it
# (ae3d.platform). PLATFORM_LIBS here is aether-ui's.
link_started=$SECONDS
"$CC" $CFLAGS $UI_FLAGS $PROGRAM_OBJECTS $(ae3d_native_link_flags) $GLFW_LIBS \
    $AETHER_COMPILE_FLAGS $(ae3d_runtime_link_flags "$AETHER_LIBS") $(ae3d_program_flags) $PLATFORM_LIBS \
    -o "$OUT"

echo "built: $OUT (aetherc $aetherc_seconds s, cc $cc_seconds s, link $((SECONDS - link_started)) s)"
