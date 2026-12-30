#!/usr/bin/env bash
# A throwaway, not for merging: which commit of batch 5 a walked ramp fails from,
# and on the tip the suites a run's arrival, a crouch's rise and a size's fit are in.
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
for t in test_go_to test_stances test_gait_size test_use test_use_files test_net_use test_unseen_figures test_animgraph; do
    [ -f tests/$t.ae ] || continue
    build tests/$t.ae $t || continue
    run $t.new $t &
done
wait
grep -aHE "FAIL|checks passed|failure\(s\)|apart at tick|SIZE" "$out"/*.txt | sed 's/.*parity-diag.//' | cut -c1-500 | head -300
# The search: good before `lo`, bad from `hi`.
cp tests/test_ik_constraints.ae "$out/ramp.ae"
full=( 99b9ce326cebb772f3f9b0dea14329bdf878085b 6e72db641cc8faa3a029479f9d98cde68501542d bfcd073dc5b516e54353c5b45791bf944608494c 43449c943faa03995dc64ad891b85506463b0eec 09e97c9fbf1f28ab688adbdaaa65fd8192e097b8 1181cb4a61f7cff96145f1726289dc3b0d32d330 81064d6e6cf78b731d87cbe2bf9e46c5a341420b )
ramp() { # K: 0 if the ramp holds at commit K of the list
    c=${full[$1]}
    git fetch -q --depth 1 origin "$c" && git checkout -q -f --detach "$c" && git submodule update --init --force --depth 1 deps/aephysics deps/ae2d > "$out/sub.txt" 2>&1 || { echo "no $c"; return 1; }
    cp "$out/ramp.ae" tests/test_ik_constraints.ae
    build tests/test_ik_constraints.ae ramp_$1 || return 1
    run ramp.$1 ramp_$1
    grep -a "20 degree ramp" "$out/ramp.$1.txt" | cut -c1-300
    ! grep -a "20 degree ramp" "$out/ramp.$1.txt" | grep -q FAIL
}
lo=0; hi=$(( ${#full[@]} - 1 ))
if ramp 0; then
    while [ $((hi - lo)) -gt 1 ]; do
        m=$(( (lo + hi) / 2 ))
        if ramp $m; then lo=$m; else hi=$m; fi
    done
    echo "== the ramp: holds at ${full[$lo]}, not at ${full[$hi]} (the last taken as failing)"
else
    echo "== the ramp fails on main as well"
fi
# The artifact is kept of a leg that fails alone.
exit 1
