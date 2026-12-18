#!/usr/bin/env bash
# Assemble only this job's completed runs. If CI stopped early, run
# whichever suite is missing, as on a first build. Keep the same order
# on Linux, Windows and macOS for the byte-for-byte comparison.
set -euo pipefail
out="$1"
dir="${AE3D_CI_TRAIL_DIR:-}"
if [ -z "$dir" ] || [ ! -d "$dir" ]; then
    mkdir -p build
    dir="$(mktemp -d build/ci-trails.XXXXXXXX)"
fi
ensure_trail() {
    local name="$1" key="$2" file="$dir/$3"
    if [ -s "$file" ]; then
        echo "Using $name trail from the suite run"
        return
    fi
    if [ ! -f "build/$name" ] && [ ! -f "build/$name.exe" ]; then
        ./build.sh "tests/$name.ae"
    fi
    env "$key=$file.retry" "./build/$name" | tee "$file.log"
    grep -q "all checks passed" "$file.log"
    if grep -q "could not write the trail" "$file.log"; then exit 1; fi
    test -s "$file.retry"
    mv "$file.retry" "$file"
}
ensure_trail test_determinism AE3D_DETERMINISM_TRAIL physics
ensure_trail test_net_anim AE3D_ANIM_TRAIL anim
cat "$dir/physics" "$dir/anim" > "$out.part"
mv "$out.part" "$out"
