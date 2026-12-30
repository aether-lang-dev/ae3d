#!/usr/bin/env bash
# A throwaway, not for merging: what moved placed over the pool, its suites, and what the recording costs with and without.
# The Windows leg builds the bench and the test for a machine with a card.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform")
        out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"; mkdir -p "$out"; out=$(cd "$out" && pwd)
        kept() { # DIR FILE NAME
            ./build.sh "$2" "$3" > "$out/build_$1_$3.txt" 2>&1; echo "== $1 $3 build exit $? at $SECONDS s, warnings $(grep -c 'warning\[' "$out/build_$1_$3.txt")"
            grep -nE "error" -A6 "$out/build_$1_$3.txt" | head -40
            mkdir -p "$out/$1"; cp build/"$3".exe build/*.dll "$out/$1/"
        }
        kept new benchmarks/bench_record.ae record
        kept new tests/test_passes_apart.ae apart
        git fetch -q --depth 1 origin 0e4fef7d4b73891dbb87e0ecdd8c506544ef59de
        git rm -rq --cached src > /dev/null; git checkout -f FETCH_HEAD -- src
        kept old benchmarks/bench_record.ae record
        ls -la "$out"/new "$out"/old
        exit 1 ;;
esac
[ "$(uname -s) ${AE3D_CI_SHARD:-}" = "Linux 0/6" ] || { echo "nothing to do on this runner"; exit 0; }
export AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"; mkdir -p "$out"; out=$(cd "$out" && pwd)
nproc
build() { ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && { echo "== $2 built at $SECONDS s, warnings $(grep -c 'warning\[' "$out/build_$2.txt")"; return 0; }; echo "== $2 does not build"; grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -60; return 1; }
run() { # TAG NAME VAR=..
    tag=$1; exe=$2; shift 2; at=$SECONDS
    env "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $((SECONDS - at)) s, $(grep -c '  FAIL' "$out/$tag.txt") failed; $(tail -n 1 "$out/$tag.txt" | cut -c1-200)"
    grep -aE "  FAIL" "$out/$tag.txt" | cut -c1-260 | head -20
}
build tests/test_passes_apart.ae apart && { run apart apart X=1; run apart2 apart X=1; run apartval apart AE3D_VK_VALIDATION=1; grep -aE "alidation|VUID" "$out/apartval.txt" | sort | uniq -c | head -8; }
grep -a "placed by the pool" "$out/apart.txt"
for t in test_second_scene test_backend_parity test_ray_occlusion test_vk_prepass test_shadow_batches test_lamp_shadows test_batch test_batching test_glows test_instance_streams test_instance_uploads test_view_swap test_device_memory; do
    [ -f tests/$t.ae ] && build tests/$t.ae $t && run $t $t X=1
done
# The bench small, so that the software device leaves the threads to the recording, and each frame waited for.
small() { sed -i 's/^const WIDTH = 1920/const WIDTH = 160/; s/^const HEIGHT = 1080/const HEIGHT = 90/; s/^const WARM = 40/const WARM = 12/; s/^        profiler.frame_end()/        _w = core.backend_frame_pixels(\&backend)\n        profiler.frame_end()/' benchmarks/bench_record.ae; git diff --stat -- benchmarks; }
small
build benchmarks/bench_record.ae new
cp src/ae3d/vulkan/module.ae v.txt
sed -i 's/^const PLACES_LEAST = 64/const PLACES_LEAST = 100000/' src/ae3d/vulkan/module.ae
git diff --stat -- src
build tests/test_passes_apart.ae serial && run serial serial X=1
cp v.txt src/ae3d/vulkan/module.ae
sed -i 's/vkmesh.instances_pack(b.handle, b.instances, at - b.written_from, stop - b.written_from)/vkmesh.instances_pack(b.handle, b.instances, at - b.written_from, stop - b.written_from - 1)/' src/ae3d/vulkan/module.ae
git diff --stat -- src
build tests/test_passes_apart.ae short && run short short X=1
git fetch -q --depth 1 origin 0e4fef7d4b73891dbb87e0ecdd8c506544ef59de
git rm -rq --cached src > /dev/null; git checkout -f FETCH_HEAD -- src
build benchmarks/bench_record.ae old
for i in 1 2 3; do for e in old new; do run bench_${e}_rays0_$i $e AE3D_BENCH_RAYS=0 AE3D_BENCH_FRAMES=100; done; done
for i in 1 2; do for e in old new; do run bench_${e}_rays1_$i $e AE3D_BENCH_RAYS=1 AE3D_BENCH_FRAMES=60; done; done
grep -aH "vulkan: record\|draws," "$out"/bench_*.txt | sed 's/.*parity-diag.//'
grep -a "" "$out/bench_old_rays0_2.txt" "$out/bench_new_rays0_2.txt" "$out/bench_old_rays1_2.txt" "$out/bench_new_rays1_2.txt" | sed 's/.*parity-diag.//' | head -300
exit 1
