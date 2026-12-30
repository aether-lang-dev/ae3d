#!/usr/bin/env bash
# A throwaway, not for merging: the occlusion's shaders generated, its suites, and each with a rule taken out.
[ "$(uname -s) ${AE3D_CI_SHARD:-}" = "Linux 0/6" ] || { echo "nothing to do on this runner"; exit 0; }
export AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"; mkdir -p "$out"; out=$(cd "$out" && pwd)
nproc
glslang_bin=$(./scripts/glslang.sh) && export PATH="$glslang_bin:$PATH"
build() { ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && { echo "== $2 built at $SECONDS s, warnings $(grep -c 'warning\[' "$out/build_$2.txt")"; return 0; }; echo "== $2 does not build"; grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -60; return 1; }
run() { # TAG NAME VAR=..
    tag=$1; exe=$2; shift 2; at=$SECONDS
    env "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $((SECONDS - at)) s, $(grep -c '  FAIL' "$out/$tag.txt") failed; $(tail -n 1 "$out/$tag.txt" | cut -c1-200)"
    grep -aE "  FAIL|half against|same twice|outline" "$out/$tag.txt" | cut -c1-260 | head -20
}
generate() { build tools/generate_shaders.ae generate_shaders && ./build/generate_shaders > "$out/generate_$1.txt" 2>&1; echo "== generate $1: exit $? at $SECONDS s; $(tail -n 1 "$out/generate_$1.txt" | cut -c1-200)"; }
generate new
for t in test_gpu_ssao test_gpu_lit; do build tests/$t.ae $t && run golden_$t $t AE3D_GPU_WRITE_GOLDEN=1; done
git diff --binary -- src tests/fixtures > "$out/gen.patch"; git status --short | head -30; wc -c "$out/gen.patch"
LIST="test_gpu_ssao test_gpu_lit test_quoted_hashes test_quality test_ray_occlusion test_engine_settings test_view_swap test_contact_history test_vk_prepass test_passes_apart test_ray_occlusion_moving"
for t in $LIST; do build tests/$t.ae $t && run $t $t X=1; done
for t in test_ray_occlusion test_quality; do run val_$t $t AE3D_VK_VALIDATION=1; grep -aE "alidation|VUID" "$out/val_$t.txt" | sort | uniq -c | head -8; done
cp src/ae3d/shaders/ssao/module.ae ssao.txt; cp src/ae3d/shaders/lit/module.ae lit.txt
broken() { # TAG FILE SED
    sed -i "$3" "$2"; echo "-- without $1: $(git diff --stat -- "$2" | tail -1)"
    build tests/test_gpu_ssao.ae "no_$1" && run "no_$1" "no_$1" X=1
    generate "$1"; build tests/test_ray_occlusion.ae "ray_no_$1" && run "ray_no_$1" "ray_no_$1" X=1
}
broken surface src/ae3d/shaders/ssao/module.ae 's/abs(there - here) > BLUR_NEAR \* abs(there)/abs(there - here) > 1000000.0/'
cp ssao.txt src/ae3d/shaders/ssao/module.ae
broken edge src/ae3d/shaders/lit/module.ae 's/return occlusion_edge(uv, clip_prev.w, occlusion_map)/return splat2(1.0)/'
sed -i 's/abs(there - here) > BLUR_NEAR \* abs(there)/abs(there - here) > 1000000.0/' src/ae3d/shaders/ssao/module.ae
broken both src/ae3d/shaders/lit/module.ae 's/^$//'
exit 1
