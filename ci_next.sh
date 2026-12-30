#!/usr/bin/env bash
# A throwaway, not for merging. linux-3: a start's textures (#2169), whole and
# in blocks, one by one and over the pool, and the start's own table by parts;
# linux-4: occlusion by ray, its second try (#2092), with shaders written afresh.
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    Linux*" suites 2/6") leg=start ;;
    Linux*" suites 3/6") leg=trail ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_BACKENDS=vulkan
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
root=$PWD
nproc
build() { # FILE NAME
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && { echo "== $2 builds"; grep -n "warning:" "$out/build_$2.txt" | head -5; return 0; }
    echo "== $2 does not build"
    grep -nE "error|warning" -A8 "$out/build_$2.txt" | head -60
    return 1
}
ran() { # NAME
    build "tests/$1.ae" "$1" || return
    timeout 900 "./build/$1" > "$out/$1.txt" 2>&1
    echo "== $1 exit $?"
    tail -40 "$out/$1.txt" | cut -c1-300
}
from() { # BRANCH DIR
    git clone -q --depth 3 --branch "$1" --recurse-submodules --shallow-submodules https://github.com/aether-lang-dev/ae3d.git "$2" && cd "$2" && git rev-parse HEAD
}
if [ "$leg" = start ]; then
    from feat/textures-over-the-pool-2169 "$root/../dry" || exit 1
    for t in test_texture_lay test_start_uploads test_texture_stream test_texture_release; do ran $t; done
    build benchmarks/bench_texture_start.ae bench_texture_start &&
        AE3D_BENCH_MODELS=24 AE3D_BENCH_SIZE=512 timeout 1200 ./build/bench_texture_start 2>&1 | tee "$out/bench.txt"
    from feat/start-settings-2169 "$root/../light" || exit 1
    head=$(git rev-parse HEAD)
    race() { # NAME
        build examples/race_track.ae race_track && for r in 1 2 3; do
            AE3D_START_TIMES=1 AE3D_WIDTH=320 AE3D_HEIGHT=180 AE3D_RAIN=10 AE3D_FRAMES=2 timeout 600 ./build/race_track > "$out/race_$1$r.txt" 2>&1
            echo "== race $1 $r exit $?"; grep -a " ms" "$out/race_$1$r.txt" | head -40
        done
    }
    git checkout -q 2a5418850 && race before
    git checkout -q "$head" && race after
    ran test_clouds
else
    bin=$(sh scripts/glslang.sh) || { echo "no glslang"; exit 1; }
    export PATH="$bin:$PATH"
    from fix/occlusion-trail-2092 "$root/../sig" || exit 1
    cp "$root/scripts/fresh_shaders.sh" scripts/ && bash scripts/fresh_shaders.sh "$out" > "$out/fresh.txt" 2>&1; echo "== fresh exit $?"; tail -30 "$out/fresh.txt"
    export AE3D_KEEP=1 AE3D_PROBE_PNG="$out"
    for t in test_gpu_signal test_ray_occlusion_moving test_ray_occlusion test_quoted_hashes; do ran $t; done
    cp build/*.png "$out/" 2>/dev/null
fi
echo "== all after ${SECONDS} s"
exit 1
