#!/bin/sh
# Renders the App Store search results creative asset to en-US/, 3840 × 2560 PNG with no alpha
# channel. Uses the Mac series' renderer. Run from anywhere: sh AppStore/Search/render.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin="${TMPDIR:-/tmp}/mindrop-screenshots"
mkdir -p "$here/en-US" "$bin"
swiftc -O -o "$bin/render-page" "$here/../Mac/source/RenderPage.swift" 2>/dev/null
"$bin/render-page" "$here/source/search-result.html" "$here/en-US/search-result.png" 3840 2560
