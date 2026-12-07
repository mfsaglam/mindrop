#!/bin/sh
# Renders the Apple Watch App Store screenshots to en-US/, 416 × 496 PNG with no alpha channel.
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin="${TMPDIR:-/tmp}/mindrop-screenshots"
mkdir -p "$here/en-US" "$bin"
swiftc -O -o "$bin/render-page" "$here/../Mac/source/RenderPage.swift" 2>/dev/null
for n in 1 2 3; do
  "$bin/render-page" "$here/source/screens.html" "$here/en-US/0$n.png" 416 496 "$n"
done
