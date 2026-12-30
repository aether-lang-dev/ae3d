#!/usr/bin/env bash
# A throwaway, not for merging: the shaders of feat/roads-and-shelter and of
# feat/water-under-smoke-2163 over it,
# its suites on a software device, and its new checks against the sources before
# it, where each has to fail. What is left goes up as the job's artifact.
OLD=40666c3cdb53a0024cc66acb5ea776b5cafce031
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    MINGW*" platform "*|MSYS*" platform "*|UCRT*" platform "*) ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
SECONDS=0
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_PROGRAM_CFLAGS="${AE3D_PROGRAM_CFLAGS:--O1}"
command -v ccache >/dev/null && export AE3D_CC_LAUNCHER="${AE3D_CC_LAUNCHER:-ccache}"
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
log="$out/suites.txt"; : > "$log"
say() { echo "[$((SECONDS / 60))m] $*" | tee -a "$log"; }
bin=$(./scripts/glslang.sh) || { echo "no glslang"; exit 1; }
export PATH="$bin:$PATH"
{ uname -a; (glslang --version || glslangValidator --version) 2>/dev/null | head -3; git rev-parse HEAD; } | tee "$out/made_with.txt"

# A software device: a hosted Windows has none. The loader takes no path from the
# environment of a process with an administrator's rights, so the registry names
# the driver.
pacman -S --noconfirm --needed mingw-w64-ucrt-x86_64-mesa mingw-w64-ucrt-x86_64-vulkan-loader mingw-w64-ucrt-x86_64-vulkan-tools >"$out/mesa.txt" 2>&1
say "mesa: pacman exit $?"
icd=$(ls /ucrt64/share/vulkan/icd.d/lvp_icd*.json 2>/dev/null | head -1)
if [ -n "$icd" ]; then
    MSYS2_ARG_CONV_EXCL='*' reg.exe add 'HKLM\SOFTWARE\Khronos\Vulkan\Drivers' /v "$(cygpath -w "$icd")" /t REG_DWORD /d 0 /f >>"$out/mesa.txt" 2>&1
    export VK_DRIVER_FILES="$(cygpath -w "$icd")" VK_ICD_FILENAMES="$(cygpath -w "$icd")"
fi
vulkaninfo --summary 2>&1 | grep -E 'deviceName|driverInfo|apiVersion|ERROR' | head -4 | tee -a "$log"

# The sources before it, built beside: the new checks in them.
{
    git fetch -q --depth 1 origin $OLD && git worktree add -f --detach ../ae3d-before $OLD &&
    cp tests/test_shelter_drawn.ae tests/test_glossy_reflections.ae tests/test_smoke_light.ae ../ae3d-before/tests/ &&
    cd ../ae3d-before && ./build.sh tests/test_shelter_drawn.ae && ./build.sh tests/test_glossy_reflections.ae && ./build.sh tests/test_smoke_light.ae
} >"$out/before.build.txt" 2>&1 &
before=$!

./scripts/fresh_shaders.sh "$out"
say "fresh_shaders exit $?"
for f in "$out"/*.log; do [ -f "$f" ] && { echo "== $f"; tail -30 "$f"; }; done
git diff --stat -- src tests examples | tail -5
wait $before; say "the sources before it: built, exit $?"
tail -3 "$out/before.build.txt"

LATE=2520   # seconds: the leg has an hour, and one cut short keeps nothing
run() {     # name to print, program, folder it runs in
    [ $SECONDS -gt $LATE ] && { say "== $1 not run, no time"; return; }
    (cd "${3:-.}" && timeout 600 "$2") >"$out/$1.txt" 2>&1
    say "== $1 exit $?"
    grep -aE "FAIL|SKIP|checks" "$out/$1.txt" | head -30 | tee -a "$log"
}
try() {     # name to print, suite
    [ $SECONDS -gt $LATE ] && { say "== $1 not run, no time"; return; }
    if ./build.sh "tests/$2.ae" "$1" >"$out/$1.build.txt" 2>&1; then
        rm -f "$out/$1.build.txt"; run "$1" "./build/$1"
    else
        say "== $1 does not build"; grep -aE "error" -A6 "$out/$1.build.txt" | head -30 | tee -a "$log"
    fi
}
try test_shelter_drawn test_shelter_drawn
run before_shelter_drawn ./build/test_shelter_drawn ../ae3d-before
try test_smoke_light test_smoke_light
run before_smoke_light ./build/test_smoke_light ../ae3d-before
try test_shelter test_shelter
try test_body_boxes test_body_boxes
try test_seen_bumps test_seen_bumps
# What of it has no form in the sources before: each rule taken out by itself.
without() {   # name, suite, file, what sed does to it
    cp "$3" "$out/keep"
    sed -i "$4" "$3"
    cmp -s "$3" "$out/keep" && say "$1 changed nothing"
    try "$1" "$2"
    cp "$out/keep" "$3"; rm -f "$out/keep"
}
s=src/ae3d/shelter/module.ae
without without_parts test_shelter $s 's/^const BUILD = 8/const BUILD = 1/'
without without_room test_shelter $s 's/^const MOST = 4/const MOST = 2/'
without without_crowns test_shelter $s 's/{ s\.trees = s\.trees + 1 }/{ s.trees = 0 }/'
without without_lots test_shelter src/ae3d/shaders/lit/module.ae 's/^    lot = cloud_hash(.*/    lot = float_of(which - (which \/ 4) * 4) \/ 4.0/'
without without_least test_body_boxes src/ae3d/bodyboxes/module.ae 's/half, texel \* 0\.5)/half, 0.0)/'
without without_seen test_seen_bumps src/ae3d/shaders/lit/module.ae 's/^    if over <= 0\.0 || level < 0\.001 || rise < 0\.05 { return n }/    if rise < 2.0 { return n }/'
try test_glossy_reflections test_glossy_reflections
run before_glossy_reflections ./build/test_glossy_reflections ../ae3d-before
# A point's share of a wide cell rounded to the nearest: the shader by itself is
# made again, in the only file that holds it, and put back.
if [ $SECONDS -lt $LATE ]; then
    cp src/ae3d/shaders/module.ae "$out/keep1"; cp -r src/ae3d/vkspirv "$out/keep2"
    sed -i 's/(every == 0 ? 0\.5 : odds(uint(k), uint(cell)))/0.5/' src/ae3d/shaders/module.ae
    cmp -s src/ae3d/shaders/module.ae "$out/keep1" && say "without_odds changed nothing"
    ./build.sh tools/generate_shaders.ae odds_shaders >"$out/odds.txt" 2>&1 && ./build/odds_shaders >>"$out/odds.txt" 2>&1
    say "without_odds: shaders exit $?"
    try without_odds test_smoke_light
    cp "$out/keep1" src/ae3d/shaders/module.ae; rm -rf src/ae3d/vkspirv; mv "$out/keep2" src/ae3d/vkspirv; rm -f "$out/keep1"
fi
# The map's times: a software device's, an indication and no more.
sed 's/engine\.set_size(e, 1920, 1080)/engine.set_size(e, 480, 270)/' benchmarks/bench_rain.ae > benchmarks/bench_rain_small.ae
if [ $SECONDS -lt $LATE ] && ./build.sh benchmarks/bench_rain_small.ae >"$out/bench.build.txt" 2>&1; then
    rm -f "$out/bench.build.txt"
    AE3D_BENCH_FRAMES=16 timeout 400 ./build/bench_rain_small >"$out/bench_rain.txt" 2>&1
    say "== bench_rain exit $?"; tail -12 "$out/bench_rain.txt" | tee -a "$log"
fi
for t in test_quoted_hashes test_splashes test_skin test_wet_road test_soaking test_porosity test_rain_rings test_gpu_sea test_smoke_drawn test_lamp_shadows test_gpu_lit_rq test_vk_stages test_backend_parity; do try $t $t; done
for t in test_gpu_lit test_gpu_depth test_gpu_pick test_gpu_crowd; do run $t ./build/fresh_$t; done
say end
# The artifact is kept of a leg that fails alone.
exit 1
