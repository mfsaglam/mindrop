#!/bin/sh
# Renders the Mac App Store screenshots to en-US/, 2880 × 1800 PNG with no alpha channel.
# Run from anywhere: sh AppStore/Mac/render.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin="${TMPDIR:-/tmp}/mindrop-screenshots"
mkdir -p "$here/en-US" "$bin"
swiftc -O -o "$bin/render-page" "$here/source/RenderPage.swift" 2>/dev/null
for n in 1 2 3 4 5 6 7 8; do
  "$bin/render-page" "$here/source/screens.html" "$here/en-US/0$n.png" 2880 1800 "$n"
done
