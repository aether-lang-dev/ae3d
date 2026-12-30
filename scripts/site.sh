#!/usr/bin/env bash
# The web page about 2D pages in a 3D world (web/), its pictures drawn now by
# the examples it describes.
#
#   scripts/site.sh [directory]        default build/site
#
# AE3D_API picks the renderer (vulkan). With no display, run it under
# xvfb-run. The clock is fixed, so a machine draws the same frames each time.
# Exits 1 if an example does not build, run, or leave its picture.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-build/site}"
mkdir -p "$out" build
export AE3D_API="${AE3D_API:-vulkan}" AE3D_HIDDEN=1 AE3D_WIDTH=1280 AE3D_HEIGHT=720 AE3D_TICK=10

for name in page_shapes scene2d_page aevg_panel; do
    ./build.sh "examples/$name.ae" > "build/site_$name.log" 2>&1 \
        || { echo "site: $name did not build"; tail -20 "build/site_$name.log"; exit 1; }
done

# example, frames at ten to the second, picture
shot() {
    rm -f "$out/$3.png"
    if ! AE3D_FRAMES="$2" AE3D_SNAPSHOT="$out/$3.png" "./build/$1" > "build/site_$3.log" 2>&1 || [ ! -s "$out/$3.png" ]; then
        echo "site: $1 left no picture"; tail -20 "build/site_$3.log"; exit 1
    fi
    echo "  $3.png  $1, frame $2"
}
shot page_shapes 5 shapes
shot page_shapes 80 close
shot scene2d_page 33 page
shot aevg_panel 33 panel

made="$(git rev-parse --short HEAD 2>/dev/null || echo 'an unknown commit'), $(date -u '+%Y-%m-%d %H:%M UTC'), on $AE3D_API"
sed "s|<!-- made -->|$made|" web/index.html > "$out/index.html"
echo "site: $out/index.html"
