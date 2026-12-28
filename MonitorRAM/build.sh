#!/bin/bash
# Compila "dist/Monitor RAM.app" para Apple Silicon, con firma local (ad hoc).
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --arch arm64 --product MonitorRAM
bin="$(swift build -c release --arch arm64 --show-bin-path)/MonitorRAM"

app="dist/Monitor RAM.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$bin" "$app/Contents/MacOS/MonitorRAM"
cp Support/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "Lista: $PWD/$app"
