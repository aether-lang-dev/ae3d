#!/usr/bin/env bash
# Windows programs without a build on the PC: CI's Windows leg builds them and
# hands them back, each with the libraries it loads, as the artifact
# parity-diag-windows, for a run on the card here. A throwaway, never merged.
#
#   1. a throwaway branch from the ref to build, with this file as its ci.sh and
#      the three settings below filled in; push it, then
#          gh workflow run ci.yml -R aether-lang-dev/ae3d --ref <the branch>
#      Its other legs do nothing. Files that are not in REF (a probe) go in the
#      throwaway under extra/ by the path they have in the repo
#      (extra/tests/probe_x.ae): they are laid over REF before the build.
#   2. when the Windows leg has ended (it ends red, or the artifact is not kept):
#          gh run download <run> -R aether-lang-dev/ae3d -n parity-diag-windows -D <a new folder>
#   3. from the root of a checkout of the same REF, whose resources the programs
#      read, with no game open, one run at a time, the card under 75 C:
#          AE3D_HIDDEN=1 AE3D_AUDIO=0 <folder>/<name>.exe
# The shaders are inside the programs: REF's generated ones, or with SHADERS=1
# ones made there from REF's sources (shaders.patch in the artifact).
# built.txt says the commit, each program's size and what did not build.

REF=0e4fef7d4b73891dbb87e0ecdd8c506544ef59de
SHADERS=0                         # 1 while REF's sources are ahead of its generated shaders
TARGETS="
benchmarks/bench_posed_levels
tests/test_ray_occlusion
tests/test_crowd_prepass
tests/probe_crowd_prepass
tests/probe_faces
"                                 # FILE without .ae, or FILE:NAME, one a line

case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform" | MSYS*" platform" | UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)

# The libraries FILE loads that are not Windows' own, and those they load.
libraries() {
    ldd "$1" | awk '$2 == "=>" && $3 ~ /^\// { print $3 }' | grep -viE '^/[a-z]/windows/' | while read -r dll; do
        [ -f "$out/${dll##*/}" ] || cp "$dll" "$out/"
    done
    ldd "$1" | grep -i "not found" | sed "s|^|   ${1##*/} loads |"
}

programs() {
    extra=
    if [ -d extra ]; then
        extra=$(mktemp -d)
        cp -r extra/. "$extra/"
    fi
    git fetch --depth 1 origin "$REF" && git checkout --force --detach FETCH_HEAD || return
    git submodule update --init --force --depth 1 deps/aephysics deps/ae2d || return
    [ -n "$extra" ] && cp -r "$extra/." .
    echo "of $(git rev-parse HEAD), $REF"
    if [ "$SHADERS" = 1 ]; then
        PATH="$(./scripts/glslang.sh):$PATH" ./scripts/fresh_shaders.sh "$out"
        echo "fresh_shaders exit $?"
        for f in "$out"/*.log; do [ -f "$f" ] && tail -5 "$f"; done
    fi
    export PATH="$PWD/build:$PATH"
    for t in $TARGETS; do
        file=${t%%:*}
        name=${t##*:}
        name=${name##*/}
        began=$(date +%s)
        if ./build.sh "$file.ae" "$name" >"$out/$name.build.txt" 2>&1 && [ -f "build/$name.exe" ]; then
            rm -f "$out/$name.build.txt"
            cp "build/$name.exe" "$out/"
            libraries "build/$name.exe"
            echo "$name.exe $(stat -c %s "build/$name.exe") bytes, $(($(date +%s) - began)) s"
        else
            echo "== $name does not build"
            grep -aE "error" -A6 "$out/$name.build.txt" | cut -c1-300 | head -30
        fi
    done
    ls "$out"
}

# Read whole before it runs: the checkout above changes this file. The artifact
# is kept of a leg that fails alone.
{ programs 2>&1 | tee "$out/built.txt"; exit 1; }
