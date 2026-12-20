#!/bin/bash
# Erzeugt die PNGs im Asset-Katalog und AppIcon.icns neu.
set -euo pipefail
cd "$(dirname "$0")/../.."
RES="BlitztextMac/Resources"
SET="$RES/Assets.xcassets/AppIcon.appiconset"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

xcrun swiftc -swift-version 5 tools/app-icon/main.swift BlitztextMac/Views/BlitzMark.swift -o "$TMP/render"

ARGS=(1024 "$SET/icon_1024x1024.png")
for SIZE in 16 32 64 128 256 512; do
    ARGS+=("$SIZE" "$SET/icon_${SIZE}x${SIZE}.png" "$((SIZE * 2))" "$SET/icon_${SIZE}x${SIZE}@2x.png")
done
"$TMP/render" "${ARGS[@]}"

mkdir "$TMP/AppIcon.iconset"
for SIZE in 16 32 128 256 512; do
    cp "$SET/icon_${SIZE}x${SIZE}.png" "$SET/icon_${SIZE}x${SIZE}@2x.png" "$TMP/AppIcon.iconset/"
done
iconutil -c icns "$TMP/AppIcon.iconset" -o "$RES/AppIcon.icns"
echo "Icon erneuert."
