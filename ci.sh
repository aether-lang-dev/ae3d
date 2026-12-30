#!/usr/bin/env bash
# A throwaway, not for merging: a leg each for four branches' own checks.
# The Windows leg builds the bench and the test for a machine with a card.
case "$(uname -s) ${AE3D_CI_TIER:-}" in
    MINGW*" platform"|MSYS*" platform"|UCRT*" platform")
        out="${AE3D_PARITY_DUMP_FAILED:-parity-diag}"; mkdir -p "$out"; out=$(cd "$out" && pwd)
        kept() { # DIR FILE NAME
            ./build.sh "$2" "$3" > "$out/build_$1_$3.txt" 2>&1; echo "== $1 $3 build exit $? at $SECONDS s, warnings $(grep -c 'warning\[' "$out/build_$1_$3.txt")"
            grep -nE "error" -A6 "$out/build_$1_$3.txt" | head -40
            mkdir -p "$out/$1"; cp build/"$3".exe build/*.dll "$out/$1/"
        }
        kept new benchmarks/bench_record.ae record
        kept new tests/test_passes_apart.ae apart
        git fetch -q --depth 1 origin 0e4fef7d4b73891dbb87e0ecdd8c506544ef59de
        git rm -rq --cached src > /dev/null; git checkout -f FETCH_HEAD -- src
        kept old benchmarks/bench_record.ae record
        ls -la "$out"/new "$out"/old
        exit 1 ;;
esac
case "$(uname -s) ${AE3D_CI_SHARD:-}" in
    "Linux 1/6") at=162fcd4a2500bec52243b43e3a874fc9fd6efbd9 ;;  # what the recording threads share
    "Linux 2/6") at=cbadb19a20d0d0cab9a5e235472caefbbebf847c ;;  # the drawn suites
    "Linux 3/6") at=9adecfe95a4bee2493bb2fa5a7bb22cf729422e0 ;;  # the occlusion's size
    "Linux 4/6") at=a3e0bc5a54ce9563db893faeb94c191d7e1a1e48 ;;  # the movers over the pool
    *) echo "nothing to do on this runner"; exit 0 ;;
esac
git fetch -q --depth 1 origin $at && git checkout -q -f --detach FETCH_HEAD && git submodule update --init --depth 1 deps/aephysics deps/ae2d || exit 1
git log --oneline -1
sed 's/"Linux 0\/6"/"Linux '"${AE3D_CI_SHARD%/*}"'\/6"/' ci.sh > leg.sh
exec bash leg.sh
