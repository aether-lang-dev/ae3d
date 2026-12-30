#!/usr/bin/env bash
# A throwaway, not for merging: a run onto a slot on three engines (#1533),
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
for c in df0b1b0d7927ef8a59e59025779e7223a0980029 75dd798c8ba592d5f44f57ce830c806e2f102486 08a5f50c5e8b27e778a62618ee69c282d79d8060; do
    git fetch -q --depth 1 origin $c && git checkout -q -f --detach $c && git submodule update --init --force --depth 1 deps/aephysics deps/ae2d || { echo "no $c"; continue; }
    cp probe_1533.ae tools/probe_1533.ae
    if build tools/probe_1533.ae s1533_$c; then run s1533_$c s1533_$c; echo "== $c"; grep -a "^slot" "$out/s1533_$c.txt"; fi
done
grep -aHE "FAIL|checks passed|failure\(s\)|apart at tick" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -300
# The artifact is kept of a leg that fails alone.
exit 1
