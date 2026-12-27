#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -D TESTING -parse-as-library Sources/*.swift Tests/Smoke.swift -o "$tmp/test"
"$tmp/test"
