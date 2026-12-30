#!/usr/bin/env bash
# A throwaway, not for merging: 300 knockdowns and the walk on after each, traced (#1048).
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
t=test_knockdowns
./build.sh tests/$t.ae $t > "$out/build_$t.txt" 2>&1 || { echo "== $t does not build"; grep -nE "error|FAIL" -A6 "$out/build_$t.txt" | head -40; exit 1; }
for from in 1 101 201; do
    ( AE3D_KNOCK_ALL=1 AE3D_KNOCK_TRACE=1 AE3D_KNOCK_LANDINGS=1 AE3D_KNOCK_FROM=$from timeout 1200 ./build/$t > "$out/knock.$from.txt" 2>&1; echo "== from $from exit $? $(grep -c '  FAIL' "$out/knock.$from.txt") failed" ) &
done
wait
grep -ah "walk pop" "$out"/knock.*.txt | awk '{for(i=1;i<=NF;i++){if($i=="seed")s=$(i+1);if($i=="pop")p=$(i+1);if($i=="(gaits")g=$(i+1)}; sub(":","",s); sub(")","",g); print p-g, s, $0}' | sort -rn | head -12 | tee "$out/worst.txt"
for s in $(awk '{print $2}' "$out/worst.txt" | head -6); do
    AE3D_KNOCK_ALL=1 AE3D_KNOCK_TRACE=1 AE3D_KNOCK_LANDINGS=1 AE3D_WALK_FEET=$s AE3D_KNOCK_FROM=$s AE3D_KNOCKS=1 timeout 300 ./build/$t > "$out/seed.$s.txt" 2>&1 &
done
wait
grep -aHE "FAIL|worst|past the" "$out"/knock.*.txt | sed 's/.*parity-diag.//' | cut -c1-300 | head -80
exit 1
