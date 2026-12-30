#!/usr/bin/env bash
# A throwaway, not for merging: the kerb and edge suites at each of batch 5's
# commits that change a foot's way at a side, each failing walk traced.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
cp tests/test_feet_kerbs.ae "$out/kerbs.ae"
at() { # TAG: builds and runs both suites on the sources as they are
    for t in test_feet_kerbs test_feet_edges; do
        ./build.sh tests/$t.ae ${t}_$1 > "$out/build_$t.$1.txt" 2>&1 || { echo "== $t at $1 does not build"; grep -nE "error|FAIL" -A6 "$out/build_$t.$1.txt" | head -30; continue; }
        ( timeout 900 ./build/${t}_$1 > "$out/$t.$1.txt" 2>&1; echo "== $t at $1 exit $? $(grep -c '  FAIL' "$out/$t.$1.txt") failed" ) &
    done
}
at tip
for c in 81064d6e6cf78b731d87cbe2bf9e46c5a341420b 60be1de21ca6b0990bd6e21b67ad2989a2331104 8c6987f47e3060d8a22620dda794ceaa22e162ff 99626767afbf8ce3bbc96dfd91489aefdeb77471 1181cb4a61f7cff96145f1726289dc3b0d32d330 a14045b9bf9a261380bebb8855d2b81705593b19; do
    wait
    git fetch -q --depth 1 origin "$c" && git checkout -q -f --detach "$c" && git submodule update --init --force --depth 1 deps/aephysics deps/ae2d > "$out/sub.txt" 2>&1 || { echo "no $c"; continue; }
    cp "$out/kerbs.ae" tests/test_feet_kerbs.ae
    at "${c:0:9}"
done
wait
grep -aHE "FAIL|checks passed|failure\(s\)|checks failed|m/s|TRACE" "$out"/test_*.txt | grep -v "^T " | sed 's/.*parity-diag.//' | cut -c1-330 | head -400
# The artifact is kept of a leg that fails alone.
exit 1
