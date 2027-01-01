# The engine's C, built once into a library that every program and every
# script shares.
#
# It is shared rather than a pile of objects linked into each program because a
# script is a library the host opens while it is running. On macOS and Linux a
# script can leave the engine's calls undefined and have the host resolve them;
# on Windows a DLL cannot, and the link fails on every native call the engine
# code it imported makes. Linking the same library from both sides is what the
# platform offers, and doing it on all three means one copy of the GL loader's
# state at run time rather than one per script.
#
# Sourced by build.sh, editor/build_editor.sh and scripts/build_script.sh.

ae3d_native_suffix() {
    case "${1:-$(uname -s)}" in
        Darwin) echo ".dylib" ;;
        MINGW*|MSYS*|CYGWIN*|Windows_NT) echo ".dll" ;;
        *) echo ".so" ;;
    esac
}

# Position-independent code is what a shared library is made of, and it is the
# default on macOS and on Windows. Naming it there is not harmless: MinGW warns
# that the flag is ignored, and ci.sh reads a warning in a build log as a
# failure.
ae3d_native_pic_flag() {
    case "$(uname -s)" in
        Darwin|MINGW*|MSYS*|CYGWIN*|Windows_NT) echo "" ;;
        *) echo "-fPIC" ;;
    esac
}

# Where a program or a script says the library will be, relative to itself. The
# programs sit beside it in build/; a script sits one directory down, in
# build/scripts/. Windows has no equivalent and needs none: the loader finds a
# DLL beside the executable that asked for it, and a script opened by a running
# host binds to the copy that host already has open.
ae3d_native_rpath() {
    # A whole path is the library's directory itself (a script built outside
    # this tree); a relative one is from the linked file.
    case "$1" in
        /*)
            case "$(uname -s)" in
                MINGW*|MSYS*|CYGWIN*|Windows_NT) echo "" ;;
                *) echo "-Wl,-rpath,$1" ;;
            esac
            return ;;
    esac
    case "$(uname -s)" in
        Darwin) echo "-Wl,-rpath,@loader_path/$1" ;;
        MINGW*|MSYS*|CYGWIN*|Windows_NT) echo "" ;;
        *) echo "-Wl,-rpath,\$ORIGIN/$1" ;;
    esac
}

# What to put on a link line to use it. $1 is the path from the linked file back
# to build/, empty for a program.
ae3d_native_link_flags() {
    printf '%s' "-Lbuild -lae3d_native $(ae3d_native_rpath "${1:-.}")"
}

# Where GLFW is: the named flags first, then pkg-config, then a bare -lglfw.
# A Windows checkout outside MSYS2 has no pkg-config and a hand-built GLFW in
# a prefix of its own, and the fallback -- a bare -lglfw with no include path
# -- cannot find it; naming the flags is then the only way in. Sets
# GLFW_CFLAGS and GLFW_LIBS. Every program links GLFW, not only the engine's
# library: the window and input layer (ae3d.platform) calls GLFW from Aether,
# and a Windows DLL cannot lend its imports to the program that loads it.
ae3d_glfw_flags() {
    if [ -n "${GLFW_CFLAGS:-}" ] || [ -n "${GLFW_LIBS:-}" ]; then
        GLFW_CFLAGS="${GLFW_CFLAGS:-}"
        GLFW_LIBS="${GLFW_LIBS:-}"
    elif command -v pkg-config >/dev/null 2>&1 && pkg-config --exists glfw3; then
        GLFW_CFLAGS="$(pkg-config --cflags glfw3)"
        GLFW_LIBS="$(pkg-config --libs glfw3)"
    else
        GLFW_CFLAGS=""
        GLFW_LIBS="-lglfw"
    fi
}
# The Vulkan headers: contrib.vulkan's C, which every program is built with,
# and the DLSS shim include vulkan.h, so it has to be found even though
# nothing links against the loader (it is opened at run time). VULKAN_CFLAGS in the environment wins, as GLFW's flags do;
# then pkg-config, Homebrew's prefix, and the LunarG SDK, which spells the
# directory Include on Windows and include everywhere else and arrives there
# as a Windows path.
ae3d_vulkan_flags() {
    if [ -n "${VULKAN_CFLAGS:-}" ]; then
        return
    fi
    VULKAN_CFLAGS=""
    if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists vulkan; then
        VULKAN_CFLAGS="$(pkg-config --cflags vulkan)"
    elif [ -d /opt/homebrew/include/vulkan ]; then
        VULKAN_CFLAGS="-I/opt/homebrew/include"
    elif [ -n "${VULKAN_SDK:-}" ]; then
        ae3d_vk_sdk="$VULKAN_SDK"
        if command -v cygpath >/dev/null 2>&1; then ae3d_vk_sdk="$(cygpath -u "$VULKAN_SDK")"; fi
        for ae3d_vk_inc in "$ae3d_vk_sdk/include" "$ae3d_vk_sdk/Include"; do
            if [ -d "$ae3d_vk_inc/vulkan" ]; then
                VULKAN_CFLAGS="-I$ae3d_vk_inc"
                break
            fi
        done
        unset ae3d_vk_sdk ae3d_vk_inc
    fi
}

ae3d_native_library() {
    printf '%s' "build/libae3d_native$(ae3d_native_suffix "${1:-}")"
}

# How floating point is compiled: every multiply and add rounded on its own,
# never fused into one instruction. An FMA rounds a*b+c once where the pair
# rounds twice, so a program that fuses and one that does not part in the last
# bit, and the networked horde (ae3d.nethorde) and aephysics are simulated on
# every peer and held to the bit (#441). x86-64 without -march has no FMA to
# fuse into; Apple Clang on arm64 fuses within an expression by default
# (-ffp-contract=on), and GCC's default outside ISO mode is `fast`, which
# fuses across statements too. Named on every compile line of every build
# script -- the engine's library, the generated program, the editor, a
# script -- so no part of a program is built the other way.
ae3d_fp_flags() {
    printf '%s' "-ffp-contract=off"
}

# Link the objects the caller has just compiled into that library. The engine's
# own dependencies are named here rather than taken from the caller: the
# editor's link line carries aether-ui's libraries, which are nothing to do
# with this, and on Windows a DLL has to resolve everything it calls.
#
#   ae3d_native_build <cc> <object directory> <cflags> <extra link libraries>
ae3d_native_build() {
    ae3d_cc="$1"
    ae3d_obj_dir="$2"
    ae3d_cflags="$3"
    ae3d_extra_libs="${4:-}"
    ae3d_lib_host="$(uname -s)"
    ae3d_lib="$(ae3d_native_library "$ae3d_lib_host")"

    ae3d_stale=0
    [ -f "$ae3d_lib" ] || ae3d_stale=1
    for ae3d_obj in "$ae3d_obj_dir"/*.o; do
        [ -e "$ae3d_obj" ] || continue
        [ "$ae3d_obj" -nt "$ae3d_lib" ] && ae3d_stale=1
    done
    [ "$ae3d_stale" = 0 ] && return 0

    ae3d_soname=""
    # Names in a crash backtrace: -rdynamic puts the library's symbols in the
    # dynamic table so backtrace_symbols_fd can name the frame that fell over,
    # rather than printing a bare address. ELF only; the linker on Windows and
    # macOS does not take it.
    ae3d_backtrace=""
    case "$ae3d_lib_host" in
        Darwin) ae3d_soname="-Wl,-install_name,@rpath/${ae3d_lib##*/}" ;;
        MINGW*|MSYS*|CYGWIN*|Windows_NT)
            # The import library is what a program links against; the DLL
            # itself is only ever loaded.
            ae3d_soname="-Wl,--out-implib,$ae3d_lib.a" ;;
        *) ae3d_soname="-Wl,-soname,${ae3d_lib##*/}"
           ae3d_backtrace="-rdynamic" ;;
    esac

    # shellcheck disable=SC2086
    "$ae3d_cc" -shared $ae3d_cflags $ae3d_backtrace "$ae3d_obj_dir"/*.o $ae3d_soname \
        $ae3d_extra_libs $(ae3d_platform_libs "$ae3d_lib_host") -o "$ae3d_lib"
}

# The Aether runtime, one per process. A script is a library of its own
# with Aether code in it, and that code calls the runtime: its strings, its
# allocations, the accounting the runtime keeps of both, its observers. Two
# runtimes in one process -- the program's and a script's -- each account
# for what the other allocated and frees, and the first string one frees
# for the other underflows its books. So the program and every script it
# loads use one runtime:
#   Linux    the program exports its symbols (-rdynamic, ae3d_program_flags)
#            and a script leaves the runtime to be found in it;
#   macOS    the same, a script linked -undefined dynamic_lookup;
#   Windows  an executable exports nothing a DLL can import, so the
#            runtime is made a DLL of its own here, from the toolchain's
#            static library whole, and the program and every script link
#            it, as both link the engine's own C (libae3d_native).
# aether-lang-dev/aether#2297 asks for the runtime and the engine as one
# library the language builds; until then this is that library on Windows.
ae3d_runtime_library() {
    printf '%s' "build/aether_runtime$(ae3d_native_suffix)"
}

# The runtime's DLL built from the toolchain's static library, when the
# DLL is missing or was built from another archive: Windows only.
#
# Which archive is said by a stamp beside the DLL, the archive's path, size
# and time: a newer-than test kept a newer toolchain's runtime when an
# older one was switched to, and linked 0.791's programs against 0.793's.
# Several builds at once (ci.sh's pool, the motion gate's 8) all found the
# DLL stale after the toolchain changed and rebuilt it over each other,
# through one scratch file: `comm: build/aether_runtime.defined: No such
# file`, `ld returned 1` or 5, in 9 of 32 (#692). One builds it now, under a
# lock, into names of its own moved into place; the rest wait and find it
# built.
#
#   ae3d_runtime_build <cc> "<the toolchain's --libs>"
ae3d_runtime_build() {
    case "$(uname -s)" in
        MINGW*|MSYS*|CYGWIN*|Windows_NT) ;;
        *) return 0 ;;
    esac
    ae3d_rt_dir=""
    for ae3d_flag in $2; do
        case "$ae3d_flag" in -L*) [ -f "${ae3d_flag#-L}/libaether.a" ] && ae3d_rt_dir="${ae3d_flag#-L}" ;; esac
    done
    if [ -z "$ae3d_rt_dir" ]; then
        echo "ae3d: the toolchain's --libs names no directory holding libaether.a" >&2
        return 1
    fi
    ae3d_rt_lib="$(ae3d_runtime_library)"
    ae3d_rt_from="$(ae3d_runtime_stamp "$ae3d_rt_dir/libaether.a")"
    ae3d_runtime_current "$ae3d_rt_lib" "$ae3d_rt_from" && return 0
    mkdir -p build
    ae3d_rt_lock="build/aether_runtime.lock"
    ae3d_rt_waited=0
    until mkdir "$ae3d_rt_lock" 2>/dev/null; do
        # A build killed while holding it leaves the lock; a rebuild takes
        # well under a minute.
        if [ "$ae3d_rt_waited" -ge 120 ]; then
            rmdir "$ae3d_rt_lock" 2>/dev/null
            ae3d_rt_waited=0
            continue
        fi
        sleep 1
        ae3d_rt_waited=$((ae3d_rt_waited + 1))
    done
    if ae3d_runtime_current "$ae3d_rt_lib" "$ae3d_rt_from"; then
        rmdir "$ae3d_rt_lock"
        return 0
    fi
    ae3d_runtime_link "$1" "$2" "$ae3d_rt_dir" "$ae3d_rt_lib"
    ae3d_rt_status=$?
    [ "$ae3d_rt_status" -eq 0 ] && printf '%s\n' "$ae3d_rt_from" > "$ae3d_rt_lib.stamp"
    rmdir "$ae3d_rt_lock"
    return "$ae3d_rt_status"
}

# What says which archive a runtime DLL was built from: its path, size and
# modification time.
ae3d_runtime_stamp() {
    printf '%s %s' "$1" "$(stat -c '%s %Y' "$1" 2>/dev/null)"
}

# Whether the DLL is there and was built from the archive `stamp` says.
#
#   ae3d_runtime_current <dll> <stamp>
ae3d_runtime_current() {
    [ -f "$1" ] && [ -f "$1.stamp" ] && [ "$(cat "$1.stamp")" = "$2" ]
}

# The DLL linked from the archive whole, into names of this build's own and
# then moved over the DLL and its import library.
#
#   ae3d_runtime_link <cc> "<the toolchain's --libs>" <archive's directory> <dll>
ae3d_runtime_link() {
    ae3d_rt_dir="$3"
    ae3d_rt_lib="$4"
    # What the runtime itself links: the toolchain's --libs without the
    # runtime's own name, and the optional libraries its archive calls into.
    # A program is given those only when it uses the module that needs them
    # (ae adds -lzstd for std.zstd), so --libs never names them; the whole
    # archive linked into one library needs every one it references. Which
    # it references is read off the archive's undefined symbols, by the
    # prefix each library's API has -- the libraries ae's own table of
    # optional ones names (tools/ae.c, optional_link_requirement).
    ae3d_rt_deps=""
    for ae3d_flag in $2; do
        [ "$ae3d_flag" = "-laether" ] || ae3d_rt_deps="$ae3d_rt_deps $ae3d_flag"
    done
    # Undefined in the archive as a whole: named by a member and defined by
    # none (PCRE2 is built into it, so its calls resolve inside).
    # Its own directory, the DLL under its own name in it: the import
    # library records the name it was linked as, and a program linked
    # against aether_runtime.<pid>.dll's could not load.
    ae3d_rt_new="build/aether_runtime.$$"
    rm -rf "$ae3d_rt_new"
    mkdir -p "$ae3d_rt_new"
    nm --defined-only "$ae3d_rt_dir/libaether.a" 2>/dev/null | awk 'NF >= 3 {print $3}' | sort -u > "$ae3d_rt_new/defined"
    ae3d_rt_undefined=" $(nm -u "$ae3d_rt_dir/libaether.a" 2>/dev/null | awk 'NF && $NF !~ /:$/ {print $NF}' | sort -u |
        comm -23 - "$ae3d_rt_new/defined" | tr '\n' ' ')"
    case "$ae3d_rt_undefined" in *ZSTD_*) ae3d_rt_deps="$ae3d_rt_deps -lzstd" ;; esac
    case "$ae3d_rt_undefined" in *nghttp2_*) ae3d_rt_deps="$ae3d_rt_deps -lnghttp2" ;; esac
    case "$ae3d_rt_undefined" in *pcre2_*) ae3d_rt_deps="$ae3d_rt_deps -lpcre2-8" ;; esac
    # std.brotli's decoder (BrotliDecoder*) is libbrotlidec's, beside the
    # encoder's libbrotlienc; both stand on libbrotlicommon.
    case "$ae3d_rt_undefined" in *BrotliDecoder*) ae3d_rt_deps="$ae3d_rt_deps -lbrotlidec" ;; esac
    case "$ae3d_rt_undefined" in *Brotli*) ae3d_rt_deps="$ae3d_rt_deps -lbrotlienc -lbrotlicommon" ;; esac
    case "$ae3d_rt_undefined" in *" fy_"*) ae3d_rt_deps="$ae3d_rt_deps -lfyaml" ;; esac
    # shellcheck disable=SC2086
    ae3d_rt_name="${ae3d_rt_lib##*/}"
    if ! "$1" -shared -Wl,--whole-archive "$ae3d_rt_dir/libaether.a" -Wl,--no-whole-archive \
        -Wl,--out-implib,"$ae3d_rt_new/$ae3d_rt_name.a" $ae3d_rt_deps -o "$ae3d_rt_new/$ae3d_rt_name"; then
        rm -rf "$ae3d_rt_new"
        return 1
    fi
    mv -f "$ae3d_rt_new/$ae3d_rt_name" "$ae3d_rt_lib" && mv -f "$ae3d_rt_new/$ae3d_rt_name.a" "$ae3d_rt_lib.a"
    ae3d_rt_moved=$?
    rm -rf "$ae3d_rt_new"
    return "$ae3d_rt_moved"
}

# The toolchain's --libs as a program or a script links them: the runtime
# is the shared one on Windows, the static library elsewhere (where the
# program exports it).
#
#   ae3d_runtime_link_flags "<the toolchain's --libs>"
ae3d_runtime_link_flags() {
    case "$(uname -s)" in
        MINGW*|MSYS*|CYGWIN*|Windows_NT)
            ae3d_rt_out="-Lbuild -laether_runtime"
            for ae3d_flag in $1; do
                [ "$ae3d_flag" = "-laether" ] || ae3d_rt_out="$ae3d_rt_out $ae3d_flag"
            done
            printf '%s' "$ae3d_rt_out" ;;
        *) printf '%s' "$1" ;;
    esac
}

# What every program is linked with beyond its libraries: on Linux its
# symbols exported, so a script it loads finds the runtime in it.
ae3d_program_flags() {
    case "$(uname -s)" in
        Linux|FreeBSD) printf '%s' "-rdynamic" ;;
        *) printf '%s' "" ;;
    esac
}

# DLSS through NVIDIA Streamline: the C++ shim (native/dlss/streamline.cpp) when
# AE3D_STREAMLINE_ROOT names the SDK, the stub (native/dlss/stub.c),
# which says DLSS was not built in, otherwise. Whichever is built, the
# other's object is dropped from the object directory so the library links
# one of them.
#
#   ae3d_dlss_source <object directory>
ae3d_dlss_source() {
    if [ -n "${AE3D_STREAMLINE_ROOT:-}" ] && [ -f "$AE3D_STREAMLINE_ROOT/include/sl.h" ]; then
        rm -f "$1/stub.o"
        printf '%s' "native/dlss/streamline.cpp"
    else
        rm -f "$1/streamline.o"
        printf '%s' "native/dlss/stub.c"
    fi
}

# The engine's native sources: every file the native library is built from,
# the DLSS shim or its stub by what the machine has, and aephysics's one C
# file (the threads' helpers and the contact solver's vector lanes). One list
# for build.sh and editor/build_editor.sh alike: two copies of it drifted, and
# a file removed from one was still compiled by the other.
#
#   ae3d_native_sources <object directory> <aephysics root>
ae3d_native_sources() {
    list="native/platform/crash.c native/platform/console.c native/platform/glfw_native.c native/platform/shared_image.c"
    list="$list $(ae3d_dlss_source "$1") $2/aephysics/native/aephysics_native.c"
    if [ "$(uname -s)" = "Darwin" ]; then
        list="$list native/platform/metal_surface.m"
    fi
    printf '%s' "$list"
}

# The C files the generated program names (`// aether-source:`, from the
# modules' @source) less the engine's own under native/. The engine's modules
# name those so `ae build` and `ae run` compile them in; a program built here
# links the engine's shared library, which already carries them, and a second
# copy would be a second crash handler and the DLSS stub in front of the
# Streamline shim.
#
#   ae3d_program_sources <generated C> <repository root>
ae3d_program_sources() {
    ae3d_engine="$(cd "$2/native" && pwd -P)"
    ae3d_out=""
    for ae3d_src in $(sed -n 's|^// aether-source: ||p' "$1" | tr '\\' '/'); do
        ae3d_dir="$(cd "$(dirname "$ae3d_src")" && pwd -P)"
        case "$ae3d_dir/" in
            "$ae3d_engine/"*) ;;
            *) ae3d_out="$ae3d_out $ae3d_src" ;;
        esac
    done
    printf '%s' "$ae3d_out"
}

# The directories the generated program's headers are in (`// aether-include:`,
# from the modules' @c_include), as -I flags. The generated C includes a
# header by the name its @c_include gives, and `ae build` puts the module's
# own directory on the include path for it (aether#1986). Not read, a header
# named from its module's directory was found only where a -I happened to
# point there: contrib.vulkan.vk's "../aether_vulkan_compat.h" (Aether
# 0.796) failed every program that draws.
#
#   ae3d_program_includes <generated C>
ae3d_program_includes() {
    ae3d_out=""
    for ae3d_dir in $(sed -n 's|^// aether-include: ||p' "$1" | tr '\\' '/' | tr -d '\r'); do
        ae3d_out="$ae3d_out -I$ae3d_dir"
    done
    printf '%s' "$ae3d_out"
}

# The compiler and the flags a native source takes: C++ for the shim, with
# the SDK's headers and without the runtime the engine's library does not
# link (no exceptions, no RTTI, nothing from the standard library).
#
#   ae3d_native_compiler <cc> <source>
ae3d_native_compiler() {
    case "$2" in
        *.cpp) printf '%s' "${CXX:-g++}" ;;
        *) printf '%s' "$1" ;;
    esac
}
ae3d_native_extra_flags() {
    case "$1" in
        *.cpp) printf '%s' "-std=c++17 -fno-exceptions -fno-rtti -Wno-deprecated-declarations -I$AE3D_STREAMLINE_ROOT/include" ;;
        *.m) printf '%s' "-fobjc-arc" ;;
        *) printf '%s' "" ;;
    esac
}
