#!/bin/sh
# Renders the website's pictures of the app's pieces into docs/assets/art/, as PNGs with a
# transparent ground (RENDER_ALPHA=1). Run from anywhere: sh AppStore/Web/render.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
out="$here/../../docs/assets/art"
bin="${TMPDIR:-/tmp}/mindrop-screenshots"
mkdir -p "$out" "$bin"
swiftc -O -o "$bin/render-page" "$here/../Mac/source/RenderPage.swift" 2>/dev/null
RENDER_ALPHA=1 "$bin/render-page" "$here/source/ideas.html" "$out/ideas-cards.png" 1120 860
RENDER_ALPHA=1 "$bin/render-page" "$here/source/mac-panel.html" "$out/mac-panel-hotel-address.png" 1080 1487
RENDER_ALPHA=1 "$bin/render-page" "$here/source/capture.html" "$out/capture-new-memory.png" 1200 1440
RENDER_ALPHA=1 "$bin/render-page" "$here/source/folders.html" "$out/folders-paris-trip.png" 1200 660
