#!/usr/bin/env bash
# A throwaway, not for merging: the shaders of feat/wet-told-1926, its suites
# on the software device and stills of its bench. What is left goes up as the
# job's artifact.
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    "Linux suites 1/6"|"Linux suites 2/6") ;;
    MINGW*" platform "*|MSYS*" platform "*|UCRT*" platform "*) ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_PROGRAM_CFLAGS="${AE3D_PROGRAM_CFLAGS:--O1}"
SECONDS=0
LATE=2400   # seconds: the leg has an hour, and one cut short keeps nothing
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out" build/scratch
out=$(cd "$out" && pwd)
bin=$(./scripts/glslang.sh) || { echo "no glslang"; exit 1; }
export PATH="$bin:$PATH"
{ uname -a; (glslang --version || glslangValidator --version) 2>/dev/null | head -3; git rev-parse HEAD; } | tee "$out/made_with.txt"
# A software device: a hosted Windows has none. The loader takes no path from the
# environment of a process with an administrator's rights, so the registry names
# the driver.
DEVICE=no
if [ "$(uname -s)" = Linux ]; then DEVICE=yes; else
    pacman -S --noconfirm --needed mingw-w64-ucrt-x86_64-mesa mingw-w64-ucrt-x86_64-vulkan-loader mingw-w64-ucrt-x86_64-vulkan-tools >"$out/mesa.txt" 2>&1
    icd=$(ls /ucrt64/share/vulkan/icd.d/lvp_icd*.json 2>/dev/null | head -1)
    if [ -n "$icd" ]; then
        MSYS2_ARG_CONV_EXCL='*' reg.exe add 'HKLM\SOFTWARE\Khronos\Vulkan\Drivers' /v "$(cygpath -w "$icd")" /t REG_DWORD /d 0 /f >>"$out/mesa.txt" 2>&1
        export VK_DRIVER_FILES="$(cygpath -w "$icd")" VK_ICD_FILENAMES="$(cygpath -w "$icd")"
        DEVICE=yes
    fi
    vulkaninfo --summary 2>&1 | grep -E 'deviceName|driverInfo|apiVersion|ERROR' | head -4 | tee -a "$out/made_with.txt"
fi
date +%T
./scripts/fresh_shaders.sh "$out"
echo "fresh_shaders exit $?"; date +%T
for f in "$out"/*.log; do [ -f "$f" ] && { echo "== $f"; tail -30 "$f"; }; done
git diff --stat -- src tests examples | tail -60
./build.sh tools/generate_shaders.ae again >"$out/again.txt" 2>&1 && ./build/again --check >>"$out/again.txt" 2>&1
echo "generate_shaders --check exit $?"; tail -5 "$out/again.txt"
try() {   # name to print, suite
    [ $SECONDS -gt $LATE ] && { echo "== $1 not run, no time"; return; }
    if ./build.sh "tests/$2.ae" "$1" >"$out/$1.build.txt" 2>&1; then
        timeout 500 "./build/$1" >"$out/$1.txt" 2>&1
        echo "== $1 exit $?"
        grep -aE "FAIL|SKIP|checks" "$out/$1.txt" | head -20
    else
        echo "== $1 does not build"; grep -aE "error" -A6 "$out/$1.build.txt" | head -30
    fi
    rm -f "$out/$1.build.txt"
}
# The stills first: they are what is waited for.
if [ $DEVICE = yes ] && [ $SECONDS -lt $LATE ]; then
    if ./build.sh benchmarks/bench_wet_mirror.ae >"$out/bench.txt" 2>&1; then
        AE3D_BENCH_WIDTH=1280 AE3D_BENCH_PNG="$out" timeout 1000 ./build/bench_wet_mirror >"$out/bench.txt" 2>&1
    fi
    cat "$out/bench.txt" | tail -40; date +%T
fi
for t in test_quoted_hashes test_march test_gpu_ssr test_gpu_resolve test_gpu_lit test_gpu_lit_rq test_gpu_pick; do try $t $t; done
# The march's checks have to see what they were written for: the depth a hit is
# allowed without its slant, and a ground that is in its own rays' way.
m=src/ae3d/shaders/march/module.ae
cp $m "$out/march.keep"
sed -i 's/ + 0\.5 \* away \* away \* pixel_angle//' $m; cmp -s $m "$out/march.keep" && echo "mutation 1 changed nothing"; try march_no_slant test_march; cp "$out/march.keep" $m
sed -i 's/if stands < 1\.5 \* pixel_angle \* shown { return -1\.0 }/if stands < 0.0 { return -1.0 }/' $m; cmp -s $m "$out/march.keep" && echo "mutation 2 changed nothing"; try march_own_ground test_march; cp "$out/march.keep" $m
rm -f "$out/march.keep"
# The low sun over still water once more with the alpha packed as the round has
# it, all else the same: a step the new packing makes is in the one and not in
# the other. Only the leg that has the stills.
if [ $DEVICE = yes ] && [ $SECONDS -lt 1800 ]; then
    cp src/ae3d/shaders/film/module.ae "$out/film.keep"; cp scripts/old_film.txt src/ae3d/shaders/film/module.ae
    mkdir -p "$out/old_packing"
    ./scripts/fresh_shaders.sh "$out/old_packing"; echo "old packing: fresh_shaders exit $?"
    rm -f "$out/old_packing/shaders.patch"
    if ./build.sh benchmarks/bench_wet_mirror.ae bench_old >"$out/old_packing/bench.txt" 2>&1; then
        AE3D_BENCH_ONLY=glare AE3D_BENCH_WIDTH=1280 AE3D_BENCH_PNG="$out/old_packing" timeout 500 ./build/bench_old >"$out/old_packing/bench.txt" 2>&1
    fi
    tail -5 "$out/old_packing/bench.txt"
    cp "$out/film.keep" src/ae3d/shaders/film/module.ae; rm -f "$out/film.keep"; date +%T
fi
if [ $DEVICE = yes ] && [ $SECONDS -lt $LATE ]; then
    export AE3D_KEEP=1
    for t in test_ssr test_reflections_past_reach test_glossy_reflections test_wet_road test_porosity test_vk_stages test_backend_parity; do try $t $t; done
    cp build/scratch/past_reach_*.png "$out/" 2>/dev/null
    date +%T
fi
date +%T
# The artifact is kept of a leg that fails alone.
exit 1
