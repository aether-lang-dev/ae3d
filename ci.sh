#!/usr/bin/env bash
# A throwaway, not for merging: the shaders of feat/graphics-round-1 made as
# its sources call for them, on the Windows leg and on linux, whichever has a
# runner first. The patch goes up as the job's artifact.
case "$(uname -s) ${AE3D_CI_TIER:-} ${AE3D_CI_SHARD:-}" in
    MINGW*" platform "*|MSYS*" platform "*|UCRT*" platform "*) ;;
    "Linux suites none") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
bin=$(./scripts/glslang.sh) || { echo "no glslang"; exit 1; }
PATH="$bin:$PATH"
export PATH
{ uname -a; (glslang --version || glslangValidator --version) 2>/dev/null | head -3; git rev-parse HEAD; } | tee "$out/made_with.txt"
date +%T
./scripts/fresh_shaders.sh "$out"
echo "fresh_shaders exit $?"
date +%T
ls -l "$out"
for f in "$out"/*.log; do [ -f "$f" ] && { echo "== $f"; tail -30 "$f"; }; done
git diff --stat -- src tests examples | tail -60
# What was made is what the sources make, and the suites that need no device
# are content with it.
./build.sh tools/generate_shaders.ae again >"$out/again.txt" 2>&1 && ./build/again --check >>"$out/again.txt" 2>&1
echo "generate_shaders --check exit $?"
tail -5 "$out/again.txt"
for t in test_gpu_pick test_gpu_lit_rq test_gpu_lit test_quoted_hashes; do
    if ./build.sh "tests/$t.ae" "$t" >"$out/$t.build.txt" 2>&1; then
        "./build/$t" >"$out/$t.txt" 2>&1
        echo "== $t exit $?"
        grep -aE "FAIL|checks" "$out/$t.txt" | head -20
    else
        echo "== $t does not build"
        grep -aE "error" -A6 "$out/$t.build.txt" | head -30
    fi
    rm -f "$out/$t.build.txt"
done
date +%T
# The artifact is kept of a leg that fails alone.
exit 1
