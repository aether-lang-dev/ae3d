#!/bin/sh
# ae3d_dlss.dll: DLSS's shim as a library of its own, for a program built
# without the Streamline SDK (`ae build`, #1646). Built once on a Windows
# machine that has the SDK; a game ships the file beside its program with
# Streamline's runtime.
#
#   AE3D_STREAMLINE_ROOT=<the SDK> sh scripts/dlss_shim.sh [output directory]
set -e
cd "$(dirname "$0")/.."
out="${1:-build}"
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) ;;
    *) echo "dlss_shim.sh: Streamline runs on Windows" >&2; exit 1 ;;
esac
if [ ! -f "${AE3D_STREAMLINE_ROOT:-}/include/sl.h" ]; then
    echo "dlss_shim.sh: AE3D_STREAMLINE_ROOT does not name the Streamline SDK (include/sl.h)" >&2
    exit 1
fi
mkdir -p "$out"
# The C++ runtime inside it: a game ships no libstdc++ for it.
"${CXX:-g++}" -O2 -std=c++17 -fno-exceptions -fno-rtti -Wall -Wno-deprecated-declarations \
    "-I$AE3D_STREAMLINE_ROOT/include" ${GLFW_CFLAGS:-} \
    -shared -static -o "$out/ae3d_dlss.dll" native/dlss/streamline.cpp
echo "$out/ae3d_dlss.dll"
