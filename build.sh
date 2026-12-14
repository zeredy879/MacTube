#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source Scripts/Toolchain.sh
app="$build/MacTube.app"
resources="$app/Contents/Resources"
# Keep a previous preview bundle out of the new app's signed resources.
if [[ -d "$resources/Artwork" ]]; then
    mv "$app" "$(mktemp -d "$build/previous.XXXXXXXX")/"
fi
mkdir -p "$resources" "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
for locale in Sources/MacTube/Resources/*.lproj; do
    plutil -lint "$locale"/*.strings
    cp -R "$locale" "$resources/"
done
if [[ -n "${MACTUBE_VERSION:-}" ]]; then
    if [[ ! "$MACTUBE_VERSION" =~ ^([0-9]+\.[0-9]+\.[0-9]+)(-preview\.([1-9][0-9]{0,3}))?$ ]]; then
        echo "Invalid version: $MACTUBE_VERSION" >&2
        exit 2
    fi
    if [[ -n "${BASH_REMATCH[3]:-}" ]]; then
        plutil -replace CFBundleVersion -string "${BASH_REMATCH[3]}" "$app/Contents/Info.plist"
    fi
    plutil -replace CFBundleShortVersionString -string "${BASH_REMATCH[1]}" "$app/Contents/Info.plist"
    plutil -replace MacTubeReleaseVersion -string "$MACTUBE_VERSION" "$app/Contents/Info.plist"
fi
plutil -lint "$app/Contents/Info.plist"
swiftc "${opts[@]}" Scripts/Icon.swift -o "$build/icon"
"$build/icon" "$build/AppIcon.iconset" "$resources/AppIcon.icns"
for arch in arm64 x86_64; do
    swiftc "${opts[@]}" -O -whole-module-optimization -target "$arch-apple-macosx14.0" \
        -module-name MacTube Sources/MacTube/*.swift -o "$build/MacTube-$arch"
done
lipo -create "$build/MacTube-arm64" "$build/MacTube-x86_64" -output "$app/Contents/MacOS/MacTube"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
echo "Built $app"
if [[ "${1:-}" == "--run" ]]; then open "$app"; fi
