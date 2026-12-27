#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p dist
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Framelet.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp App.icns "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
for arch in arm64 x86_64; do
  swiftc -swift-version 5 -O -target "$arch-apple-macos15.0" -parse-as-library Sources/*.swift -o "$tmp/$arch"
done
lipo -create "$tmp/arm64" "$tmp/x86_64" -output "$app/Contents/MacOS/Framelet"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent --norsrc "$app" dist/Framelet-macOS.zip
(cd dist && shasum -a 256 Framelet-macOS.zip > SHA256SUMS)
