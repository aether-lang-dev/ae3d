#!/usr/bin/env bash
# A throwaway, not for merging: batch 5's switches over the suites linux-3 found,
# on the Windows leg alone; the outputs go up as its artifact.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
nproc
build() { # FILE NAME
    ./build.sh "$1" "$2" > "$out/build_$2.txt" 2>&1 && return 0
    echo "== $2 does not build"
    grep -nE "error|FAIL" -A6 "$out/build_$2.txt" | head -40
    return 1
}
run() { # TAG NAME VAR=..: runs build/NAME into TAG.txt
    tag=$1; exe=$2; shift 2
    env "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed"
}
for t in test_cover_corners test_stances; do
    build tests/$t.ae $t || continue
    run $t.new $t AE3D_COVER_TRACE=1
done
# The same test against the stances before the change.
if git fetch -q --depth=1 origin feat/batch-5-next 2>/dev/null; then :; fi
git show b9cadad5af481b4b445c0b64fa142c9f4e1f8550:src/ae3d/stance/module.ae > "$out/stance_old.ae" 2>/dev/null && [ -s "$out/stance_old.ae" ] && cp "$out/stance_old.ae" src/ae3d/stance/module.ae && build tests/test_cover_corners.ae cover_old && run cover.old cover_old AE3D_COVER_TRACE=1
grep -aHE "FAIL|checks passed|failure\(s\)|round the block|its ends told|into a wall|found by probe" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -200
# The artifact is kept of a leg that fails alone.
exit 1
