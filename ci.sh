#!/usr/bin/env bash
# A throwaway, not for merging: the shaders of feat/flat-bank-2188, its suites and
# those of feat/puffs-by-distance-2162 on a software device, their new checks
# against the sources before them, where each has to fail, and the picking of the
# puffs timed old against new in one program. What is left goes up as the job's
# artifact.
OLD=0e4fef7d4b73891dbb87e0ecdd8c506544ef59de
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
    cp tests/test_smoke_drawn.ae tests/test_airgrid.ae ../ae3d-before/tests/ &&
    cd ../ae3d-before && ./build.sh tests/test_smoke_drawn.ae && ./build.sh tests/test_airgrid.ae && ./build.sh tests/test_smoke_light.ae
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
try test_smoke_energy test_smoke_energy
try test_smoke_drawn test_smoke_drawn
run before_smoke_drawn ./build/test_smoke_drawn ../ae3d-before
try test_airgrid test_airgrid
run before_airgrid ./build/test_airgrid ../ae3d-before
try test_smoke_light test_smoke_light
run before_smoke_light ./build/test_smoke_light ../ae3d-before
# The picking, old and new in one program and by turns.
mkdir -p src/ae3d/airgridold && git show $OLD:src/ae3d/airgrid/module.ae > src/ae3d/airgridold/module.ae
cat > benchmarks/bench_gather.ae <<'GATHER'
// How long airgrid.gather takes with a field's smoke in the air: 144 streams of
// 240 puffs, each a trail of 20 m, down 290 m of road, among 600 other models.
import std.list
import ae3d.core
import ae3d.airgrid
import ae3d.airgridold
extern calloc(n: int, size: int) -> ptr
extern free(p: ptr)
extern clock_ns() -> long
trail(n: int, x: float, z: float, long_: float, a: float) -> *Model {
    m = core.model_new()
    core.model_set_blend(m, core.BLEND_ALPHA)
    core.model_set_soft(m, 0.5)
    core.model_enable_instancing(m, n)
    core.model_enable_point_instancing(m)
    core.model_enable_instance_colors(m)
    core.model_update_matrix(m)
    xyz = calloc(n * 3, 8) as float[]
    sizes = calloc(n, 8) as float[]
    for k in 0..n {
        s = (k as float) / (n as float)
        w = ((k * 37) % 101) as float / 101.0 - 0.5
        xyz[k * 3] = x + w * 2.0 * s
        xyz[k * 3 + 1] = 0.3 + 1.5 * s
        xyz[k * 3 + 2] = z + long_ * s
        sizes[k] = 0.4 + 2.5 * s
    }
    core.model_set_instance_positions(m, xyz as ptr, n)
    core.model_set_instance_scales(m, sizes as ptr, n)
    for k in 0..n { core.model_set_instance_extras(m, k, a * (1.0 - 0.8 * (k as float) / (n as float)), (k as float) / (n as float), 0.0) }
    free(xyz as ptr)
    free(sizes as ptr)
    return m
}
main() {
    g = airgrid.grid_new()
    o = airgridold.grid_new()
    models = list.new()
    for k in 0..600 { list.add(models, core.model_new()) }
    streams = core.env_int("G_STREAMS", 144)
    n = core.env_int("G_N", 240)
    for k in 0..streams { list.add(models, trail(n, (k % 4) as float * 1.5, 0.0 - 8.0 * ((k / 4) as float), 20.0, 0.35)) }
    eye = core.vec3(0.0, 1.2, 6.0)
    new_best = 1000000.0
    old_best = 1000000.0
    new_sum = 0.0
    old_sum = 0.0
    for t in 0..2000 {
        eye.x = (t % 7) as float * 0.1
        for side in 0..2 {
            // Each goes first every other time.
            newer = (side + t) % 2 == 0
            t0 = clock_ns()
            if newer { _g = airgrid.gather(g, models, eye) } else { _o = airgridold.gather(o, models, eye) }
            ms = ((clock_ns() - t0) as float) / 1000000.0
            if newer { new_sum = new_sum + ms ; if ms < new_best { new_best = ms } } else { old_sum = old_sum + ms ; if ms < old_best { old_best = ms } }
        }
    }
    // The same puffs, and what they stop.
    a = (airgrid.puffs(g) as float[])[0..airgrid.laid(g) * 5]
    b = (airgridold.puffs(o) as float[])[0..airgridold.laid(o) * 5]
    worst = 0.0
    if airgrid.laid(g) == airgridold.laid(o) {
        for k in 0..a.len {
            d = core.abs_of(a[k] - b[k]) / (core.abs_of(b[k]) + 0.000001)
            if d > worst { worst = d }
        }
    }
    println("gather: ${streams} x ${n}, laid ${airgridold.laid(o)} and ${airgrid.laid(g)}, a value ${worst} apart at the most of itself; best ${old_best} to ${new_best} ms, mean ${old_sum / 2000.0} to ${new_sum / 2000.0} ms")
}
GATHER
if ./build.sh benchmarks/bench_gather.ae >"$out/gather.build.txt" 2>&1; then
    for k in 1 2 3; do ./build/bench_gather | tee -a "$log"; done
    G_N=30 ./build/bench_gather | tee -a "$log"
    G_STREAMS=36 G_N=960 ./build/bench_gather | tee -a "$log"
    G_STREAMS=12 G_N=50 ./build/bench_gather | tee -a "$log"
else
    say "the picking's bench does not build"; grep -aE error -A6 "$out/gather.build.txt" | head -20 | tee -a "$log"
fi
# Each rule of the shape taken out by itself: the bank's own light, and the width.
f=src/ae3d/shaders/lit/module.ae; cp $f "$out/keep"
sed -i 's/^    flow = (3\.0 \* mu.*/    flow = mu/' $f; cmp -s $f "$out/keep" && say "without_flow changed nothing"
try without_flow test_smoke_energy; cp "$out/keep" $f; rm -f "$out/keep"
for t in test_quoted_hashes test_particles_drawn test_spray_sky test_flames test_far_impostor test_gpu_lit_rq test_vk_stages test_wet_road test_backend_parity; do try $t $t; done
for t in test_gpu_lit test_gpu_depth test_gpu_pick test_gpu_crowd; do run $t ./build/fresh_$t; done
say end
# The artifact is kept of a leg that fails alone.
exit 1
