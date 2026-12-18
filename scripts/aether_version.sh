#!/usr/bin/env bash
# Print a tree's compiler release. Comparisons against older revisions
# still need the pin embedded in their workflow.
set -euo pipefail
tree=${1:-.}
if [ -f "$tree/.github/aether-version" ]; then
    pin="$(cat "$tree/.github/aether-version")"
elif [ "$#" -gt 0 ]; then
    pin="$(sed -n 's/^  AETHER_REF: *//p' "$tree/.github/workflows/ci.yml" | head -1)"
    [ -n "$pin" ] || exit 0
else
    echo "Missing .github/aether-version" >&2
    exit 1
fi
pin=${pin%$'\r'}
if [[ ! "$pin" =~ ^v[0-9]+[.][0-9]+[.][0-9]+$ ]]; then
    echo "Expected one Aether release tag such as v0.993.0" >&2
    exit 1
fi
printf '%s\n' "$pin"
