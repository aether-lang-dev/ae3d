#!/usr/bin/env bash
# A throwaway, not for merging: the trunk's flesh read as an arm reaches it (#1099), old and
# new side by side, the same numbers and the time a step costs.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0 AE3D_PROGRAM_CFLAGS="-O2"
out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
build() { ./build.sh tests/$1.ae $1_$2 > "$out/build_$1_$2.txt" 2>&1 || { echo "== $1 $2 does not build"; grep -nE "error|FAIL" -A6 "$out/build_$1_$2.txt" | head -30; }; }
for t in test_hold_pistol test_items; do build $t new; done
cp src/ae3d/ikrig/module.ae "$out/ikrig_new.ae"
cp extra/ikrig_old.ae src/ae3d/ikrig/module.ae
for t in test_hold_pistol test_items; do build $t old; done
for n in 1 2 3 4 5; do for w in old new; do
    timeout 600 ./build/test_hold_pistol_$w > "$out/pistol.$w.$n.txt" 2>&1; echo "== pistol $w $n exit $?"
    grep -a "cost:" "$out/pistol.$w.$n.txt"
done; done
for w in old new; do timeout 900 ./build/test_items_$w > "$out/items.$w.txt" 2>&1; echo "== items $w exit $?"; done
for f in pistol.X.1 items.X; do
    diff <(grep -av "cost:\| us\b" "$out/${f/X/old}.txt") <(grep -av "cost:\| us\b" "$out/${f/X/new}.txt") > "$out/diff_${f/X/}.txt" && echo "== $f the same line for line" || { echo "== $f DIFFERS"; head -20 "$out/diff_${f/X/}.txt"; }
done
grep -aHE "FAIL|checks passed|failure\(s\)" "$out"/pistol.*.1.txt "$out"/items.*.txt | sed 's/.*parity-diag.//' | head -40
exit 1
