#!/bin/sh
# Renders the iPhone Duo App Store screenshots to en-US/, 2853 × 2007 PNG with no alpha channel.
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin="${TMPDIR:-/tmp}/mindrop-screenshots"
mkdir -p "$here/en-US" "$bin"
swiftc -O -o "$bin/render-page" "$here/../Mac/source/RenderPage.swift" 2>/dev/null
for n in 1 2 3 4 5 6 7; do
  "$bin/render-page" "$here/source/screens.html" "$here/en-US/0$n.png" 2853 2007 "$n"
done
