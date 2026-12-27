#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="$PWD/Framelet.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp App.icns "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
swiftc -swift-version 5 -target "$(uname -m)-apple-macos15.0" -parse-as-library Sources/*.swift -o "$app/Contents/MacOS/Framelet"
codesign --force --sign - "$app"
