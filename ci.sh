#!/usr/bin/env bash
# A throwaway, not for merging: how near its lock each leg is, step by step, through a
# change of stance and a jump, with the fit's switches.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
run() { # TAG NAME VAR=..
    tag=$1; exe=$2; shift 2
    env AE3D_LEGLOG=1 "$@" timeout 600 "./build/$exe" > "$out/$tag.txt" 2>&1
    echo "== $tag exit $? $(grep -c '  FAIL' "$out/$tag.txt") failed"
}
for t in test_stances test_jump; do
    ./build.sh tests/$t.ae $t > "$out/build_$t.txt" 2>&1 || { echo "== $t does not build"; grep -nE "error|FAIL" -A6 "$out/build_$t.txt" | head -30; continue; }
    more="A=1"; [ $t = test_jump ] && more="AE3D_JUMP_ONLY=4"
    [ $t = test_jump ] && more2="AE3D_JUMP_TRACE=4" || more2="B=1"
    run $t.new $t $more $more2 &
    run $t.noreach $t $more $more2 AE3D_RT_REACH=0 &
    run $t.most9995 $t $more $more2 AE3D_RT_MOST=0.9995 &
    wait
    run $t.most999 $t $more $more2 AE3D_RT_MOST=0.999 &
    run $t.most997 $t $more $more2 AE3D_RT_MOST=0.997 &
    run $t.most99 $t $more $more2 AE3D_RT_MOST=0.99 &
    wait
    run $t.notrunk $t $more $more2 AE3D_RT_TRUNK=0 &
    run $t.noease $t $more $more2 AE3D_RT_EASE=0 &
    wait
done
grep -aHE "FAIL|checks passed|failure\(s\)|fastest joint" "$out"/test_*.txt | sed 's/.*parity-diag.//' | cut -c1-330 | head -200
exit 1
