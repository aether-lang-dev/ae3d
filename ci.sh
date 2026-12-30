#!/usr/bin/env bash
# A throwaway (#2209): the new checks with the fix, then with it taken out,
# where they have to fail; and the suite that crashed under the sanitizer.
case "$(uname -s) ${AE3D_CI_SHARD:-}" in
    "Linux 0/6"|"Darwin 3/4") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
export ASAN_OPTIONS=detect_leaks=0:halt_on_error=1:detect_stack_use_after_return=0:strict_string_checks=0
unset AE3D_CC_LAUNCHER
bad=0
run() { # NAME: runs build/NAME, says its exit and what it says of the names
    ./build/$1 > out_$1.txt 2>&1; rc=$?
    echo "== $1 exit $rc"
    grep -aE "leaves the first its name|take none with them|FAIL|all checks passed" out_$1.txt
    grep -an "ERROR: AddressSanitizer" -A45 out_$1.txt | head -60
    return $rc
}
for t in test_gait_size test_gltf; do
    ./build.sh tests/$t.ae new_$t || { bad=1; continue; }
    run new_$t || bad=1
done
if [ "$(uname -s)" = Darwin ]; then
    ./build.sh tests/test_character_walls.ae new_walls || bad=1
    for i in 1 2 3 4; do
        MallocStackLogging=1 leaks --atExit -- ./build/new_walls > out.txt 2>&1
        echo "== leaks run $i with the fix, exit $?"; tail -n 4 out.txt
    done
fi
git apply -R names.patch || exit 1
echo "== without the fix"
for t in test_gait_size test_gltf; do
    ./build.sh tests/$t.ae old_$t || { bad=1; continue; }
    if run old_$t; then echo "== old_$t passed: its check proves nothing"; bad=1; fi
done
rm -rf build
CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address" AE3D_PROGRAM_CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address" ./build.sh tests/test_gltf.ae asan_old && run asan_old
git apply names.patch
rm -rf build
CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address" AE3D_PROGRAM_CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address" ./build.sh tests/test_character_walls.ae asan_new && { run asan_new || bad=1; }
exit $bad
