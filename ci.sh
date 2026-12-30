#!/usr/bin/env bash
# A throwaway, not for merging: what the recording threads share, on the first Linux leg alone.
[ "$(uname -s) ${AE3D_CI_SHARD:-}" = "Linux 0/6" ] || { echo "nothing to do on this runner"; exit 0; }
export AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_BENCH_FRAMES=60
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
nproc
build() { # FILE NAME
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && { echo "== $2 built at $SECONDS s, warnings $(grep -c 'warning\[' "$out/build_$2.txt")"; return 0; }
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -60
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed; $(tail -n 1 "$out/$tag.txt" | cut -c1-200)"
}
if build tests/test_device_memory.ae memnew; then
    for i in 1 2 3 4 5 6; do run memnew$i memnew X=1; done
    run memval memnew AE3D_VK_VALIDATION=1
fi
if build tests/test_passes_apart.ae apart; then
    run apart apart X=1
    run apartval apart AE3D_VK_VALIDATION=1
fi
if build tests/test_frame_cap.ae cap; then run cap1 cap X=1; run cap2 cap X=1; fi
cp src/ae3d/platform/module.ae plat.txt
sed -i 's/if waited { poll_events() }//' src/ae3d/platform/module.ae
if build tests/test_frame_cap.ae capold; then run capold1 capold X=1; run capold2 capold X=1; fi
cp plat.txt src/ae3d/platform/module.ae
build benchmarks/bench_lamp_casters.ae lamps
build benchmarks/bench_record.ae record && run record record X=1
for j in 1 4; do run lamps$j lamps AE3D_JOBS=$j; run lampsmove$j lamps AE3D_JOBS=$j AE3D_BENCH_MOVING=30; done
# The same test with vkhost as it was before its list had a lock.
git fetch -q --depth 1 origin b9cadad5af481b4b445c0b64fa142c9f4e1f8550
git show FETCH_HEAD:src/ae3d/vkhost/module.ae > src/ae3d/vkhost/module.ae
grep -c "sync.mutex" src/ae3d/vkhost/module.ae
if build tests/test_device_memory.ae memold; then
    for i in 1 2 3 4 5 6; do run memold$i memold X=1; done
fi
# The lamps' asking before the passes were recorded side by side.
git fetch -q --depth 1 origin 60be1de21ca6b0990bd6e21b67ad2989a2331104
git rm -rq --cached src >/dev/null; git checkout -f FETCH_HEAD -- src
if build benchmarks/bench_lamp_casters.ae lampsold; then
    for j in 1 4; do run lampsold$j lampsold AE3D_JOBS=$j; run lampsoldmove$j lampsold AE3D_JOBS=$j AE3D_BENCH_MOVING=30; done
fi
grep -aH "" "$out"/lamps*.txt | sed 's/.*parity-diag.//'
grep -aH "events read" "$out"/*.txt | sed 's/.*parity-diag.//'
grep -aHE "FAIL|failure\(s\)|SKIP|alidation|VUID" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-300 | head -100
grep -a "" "$out/record.txt" | tail -60
exit 1
