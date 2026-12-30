#!/usr/bin/env bash
# The web site (web/): a front page for Ae3D, and a folder for each subject that
# has a page of its own.
#
#   web/index.html        the front page. Its pictures are copies of the ones in
#                         docs/images, taken by name from the page itself.
#   web/aevg/index.html   Vector art in a 3D world. Its pictures are drawn now, by
#                         the examples it describes.
#
#   scripts/site.sh [directory]        default build/site
#
# AE3D_API picks the renderer (vulkan). With no display, run it under
# xvfb-run. The clock is fixed, so a machine draws the same frames each time.
# Exits 1 if an example does not build, run, or leave its picture, or if the
# front page names a picture docs/images does not have.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-build/site}"
mkdir -p "$out/aevg" "$out/img" build

# First, being quick: a wrong name is found before anything is built.
for name in $(grep -o 'src="img/[^"]*"' web/index.html | sed 's|.*img/||; s|"$||'); do
    cp "docs/images/$name" "$out/img/$name"
done

export AE3D_API="${AE3D_API:-vulkan}" AE3D_HIDDEN=1 AE3D_WIDTH=1280 AE3D_HEIGHT=720 AE3D_TICK=10

for name in page_shapes scene2d_page aevg_panel; do
    ./build.sh "examples/$name.ae" > "build/site_$name.log" 2>&1 \
        || { echo "site: $name did not build"; tail -20 "build/site_$name.log"; exit 1; }
done

# example, frames at ten to the second, picture (folder/name)
shot() {
    local log="build/site_${3//\//_}.log"
    rm -f "$out/$3.png"
    if ! AE3D_FRAMES="$2" AE3D_SNAPSHOT="$out/$3.png" "./build/$1" > "$log" 2>&1 || [ ! -s "$out/$3.png" ]; then
        echo "site: $1 left no picture"; tail -20 "$log"; exit 1
    fi
    echo "  $3.png  $1, frame $2"
}
shot page_shapes 5 aevg/shapes
shot page_shapes 80 aevg/close
shot scene2d_page 33 aevg/page
shot aevg_panel 33 aevg/panel

made="$(git rev-parse --short HEAD 2>/dev/null || echo 'an unknown commit'), $(date -u '+%Y-%m-%d %H:%M UTC'), on $AE3D_API"
for page in index.html aevg/index.html; do
    sed "s|<!-- made -->|$made|" "web/$page" > "$out/$page"
    echo "site: $out/$page"
done
