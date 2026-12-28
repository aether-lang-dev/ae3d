#!/usr/bin/env bash
# ae3d.glpass, ae3d.vkpass and ae3d.mtlpass draw in a toolkit's window, or in
# none, and ae3d.quotegen opens no window, so a program of theirs links with no
# GLFW: this builds one of each without it, the
# C the compiler writes and the sources it names and nothing of the engine's
# library, and runs it.
#
#   ./scripts/check_alone.sh
#
# Windows is left out: ae3d.glapi has GLFW's resolver there.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/native.sh
ae3d_vulkan_flags
CC="${CC:-cc}"
case "$(uname -s)" in
    Darwin) libs="-framework Cocoa -framework QuartzCore -framework Metal -framework OpenGL" ;;
    Linux) libs="-ldl -lm" ;;
    MINGW*|MSYS*|CYGWIN*) echo "check_alone: SKIP Windows"; exit 0 ;;
    *) libs="-lm" ;;
esac
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
one() {
    AETHER_LIB_DIR="$PWD/src:$PWD" aetherc "tests/fixtures/alone/$1.ae" "$work/$1.c"
    if grep -q '^// aether-link:.*glfw' "$work/$1.c"; then
        echo "check_alone: $1 asks for GLFW: $(grep -m1 '^// aether-link:' "$work/$1.c")"
        return 1
    fi
    sources="$(sed -n 's,^// aether-source: ,,p' "$work/$1.c")"
    # shellcheck disable=SC2086
    "$CC" -O1 -w $VULKAN_CFLAGS $(ae cflags --cflags) $(ae3d_program_includes "$work/$1.c") "$work/$1.c" $sources \
        $(ae cflags --libs) $libs -o "$work/$1"
    "$work/$1"
}
one glpass_alone
one vkpass_alone
one mtlpass_alone
one quotegen_alone
echo "check_alone: all four link without GLFW"
