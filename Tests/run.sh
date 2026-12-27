#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
build="$(mktemp -d -t pocket-tests)"
trap 'rm -f "$build/check"; rmdir "$build"' EXIT
swiftc -module-cache-path "$TMPDIR/pocket-arcade-modules" Pocket/Games.swift Pocket/Snake.swift Tests/main.swift -o "$build/check"
"$build/check"
