#!/usr/bin/env bash
# A throwaway (#2209): the new checks with the fix, then with it taken out,
# where they have to fail; and the suite that crashed under the sanitizer,
# without the fix, where it has to name what is read after it is freed, and with.
case "$(uname -s) ${AE3D_CI_SHARD:-}" in
    "Linux 0/6"|"Darwin 3/4") ;;
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
export AE3D_NOWIN=1 AE3D_HIDDEN=1 AE3D_AUDIO=0
export ASAN_OPTIONS=detect_leaks=0:halt_on_error=1:detect_stack_use_after_return=0:strict_string_checks=0
unset AE3D_CC_LAUNCHER
bad=0
run() { # NAME: runs build/NAME, says its exit and what it says of the names
    ./build/$1 > out_$1.txt 2>&1
    rc=$?
    echo "== $1 exit $rc"
    grep -aE "leaves the first its name|take none with them|FAIL|all checks passed" out_$1.txt
    grep -an "ERROR: AddressSanitizer" -A45 out_$1.txt | head -60
    return $rc
}
asan() { # SUITE NAME: built and run under the address sanitizer; 3 when it does not build
    CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address" AE3D_PROGRAM_CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address" ./build.sh tests/$1.ae $2 || return 3
    run $2
}
for t in test_gait_size test_gltf; do
    ./build.sh tests/$t.ae new_$t || { bad=1; continue; }
    run new_$t || bad=1
done
if [ "$(uname -s)" = Darwin ]; then
    ./build.sh tests/test_character_walls.ae new_walls || bad=1
    for i in 1 2 3 4; do
        MallocStackLogging=1 leaks --atExit -- ./build/new_walls > out.txt 2>&1
        echo "== leaks run $i with the fix, exit $?"
        tail -n 4 out.txt
    done
fi
git apply -R names.patch || exit 1
echo "== without the fix"
for t in test_gait_size test_gltf; do
    ./build.sh tests/$t.ae old_$t || { bad=1; continue; }
    if run old_$t; then
        echo "== old_$t passed: its check proves nothing"
        bad=1
    fi
done
if [ "$(uname -s)" = Linux ]; then
    echo "== without the fix, under the sanitizer"
    mv build build_plain
    asan test_character_walls asan_old_walls
    rc=$?
    if [ $rc = 0 ]; then
        echo "== the old walls passed under the sanitizer: the cause is not this"
        bad=1
    fi
    if [ $rc = 3 ]; then bad=1; fi
    asan test_gltf asan_old_gltf
    mv build build_asan_old
else
    mv build build_plain
fi
git apply names.patch || exit 1
echo "== with the fix, under the sanitizer"
asan test_character_walls asan_new_walls || bad=1
exit $bad
