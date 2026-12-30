#!/usr/bin/env bash
# A throwaway, not for merging: five drawn suites timed before and after, and each against an engine with its rule taken out.
[ "$(uname -s) ${AE3D_CI_SHARD:-}" = "Linux 0/6" ] || { echo "nothing to do on this runner"; exit 0; }
export AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_WIDTH=320 AE3D_HEIGHT=180
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"; mkdir -p "$out"; out=$(cd "$out" && pwd)
nproc
FIVE="test_gi test_grass test_ray_occlusion_moving test_vk_prepass test_stream_drive"
build() { ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && return 0; echo "== $2 does not build"; grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -40; return 1; }
run() { # TAG NAME VAR=..: its lines each with the seconds since it began
    tag=$1; exe=$2; shift 2; began=$EPOCHREALTIME
    env "$@" timeout 600 stdbuf -oL "./build/$exe" 2>&1 | while IFS= read -r l; do echo "$(awk -v a=$EPOCHREALTIME -v b=$began 'BEGIN{printf "%7.1f", a-b}') $l"; done > "$out/$tag.txt"
    echo "== $tag $(awk -v a=$EPOCHREALTIME -v b=$began 'BEGIN{printf "%.1f", a-b}') s, $(grep -c '  FAIL' "$out/$tag.txt") failed; $(tail -n 1 "$out/$tag.txt" | cut -c1-160)"
}
git fetch -q --depth 1 origin 48153be12e9ca22f7a620d783f2a9e831f1d05e7
for t in $FIVE; do git show FETCH_HEAD:tests/$t.ae > tests/${t}_was.ae; done
for t in $FIVE; do build tests/$t.ae $t; build tests/${t}_was.ae ${t}_was; done
echo "built at $SECONDS s"
for i in 1 2; do for t in $FIVE; do run ${t}_was_$i ${t}_was X=1; run ${t}_now_$i $t X=1; done; done
run stream_profile test_stream_drive AE3D_PROFILE=1
echo "timed at $SECONDS s"
# Each rule taken out once.
broken() { # TAG FILE SED TEST
    cp "$2" keep.txt; sed -i "$3" "$2"; if cmp -s "$2" keep.txt; then echo "== $1: nothing changed"; return; fi
    if build "tests/$4.ae" "no_$1"; then run "no_$1" "no_$1" X=1; grep -a "  FAIL" "$out/no_$1.txt" | cut -c1-220; fi
    cp keep.txt "$2"
}
broken relight src/ae3d/vkddgi/module.ae 's/^relight() { g_relight = true }/relight() { g_relight = false }/' test_gi
broken stroke src/ae3d/vkddgi/module.ae 's/if sun_stroke(radiance, sx, sy, sz) {/if sun_stroke(radiance, sx, sy, sz) \&\& radiance < 0.0 {/' test_gi
broken holes src/ae3d/vkrays/module.ae 's/^    if (mask & RAY_CUT) != 0 {/    if (mask \& RAY_CUT) != 0 \&\& mask < 0 {/' test_gi
broken glow src/ae3d/vkddgi/module.ae 's/floats\[1\([234]\)\] = emission\.[xyz] as f32/floats[1\1] = 0.0 as f32/' test_gi
broken filter src/ae3d/vkframe/module.ae 's/_d = gpu.set_float(q, "widest", widest)/_d = gpu.set_float(q, "widest", widest * 0.001)/' test_ray_occlusion_moving
broken software src/ae3d/vulkan/module.ae 's/^    return !vkdevice.software()$/    return true/' test_vk_prepass
broken lens src/ae3d/vkgrass/module.ae 's/if c.pixels > 0.0 && pixels > 0.0 && pixels != c.pixels {/if c.pixels < 0.0 {/; s/budget > 0.0 && since <= SETTLES \* FRAMES/budget > 0.0 \&\& since < 0/' test_grass
broken ground src/ae3d/stream/module.ae 's/^    if md == null {$/    if md == null || l.next < 100000 {/' test_stream_drive
broken budget src/ae3d/stream/module.ae 's/if attached_one && spent + cost > st.budget { return }/if attached_one \&\& spent < 0 { return }/' test_stream_drive
for t in $FIVE; do for v in was_1 now_1; do echo "---- $t $v"; cat "$out/${t}_$v.txt" | cut -c1-260; done; done
echo "---- stream profile"; grep -a "profile" "$out/stream_profile.txt" | cut -c1-200 | head -80
exit 1
