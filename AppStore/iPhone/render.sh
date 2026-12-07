#!/bin/sh
# Renders the iPhone 6.9" App Store screenshots to en-US/, 1320 × 2868 PNG with no alpha channel.
# Uses the Mac series' renderer. Run from anywhere: sh AppStore/iPhone/render.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin="${TMPDIR:-/tmp}/mindrop-screenshots"
mkdir -p "$here/en-US" "$bin"
swiftc -O -o "$bin/render-page" "$here/../Mac/source/RenderPage.swift" 2>/dev/null
for n in 1 2 3 4 5 6 7 8; do
  "$bin/render-page" "$here/source/screens.html" "$here/en-US/0$n.png" 1320 2868 "$n"
done
