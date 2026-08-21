#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/.build/manual"
APP_PATH="$BUILD_DIR/Screen Recording Lite.app"
MACOS_DIR="$APP_PATH/Contents/MacOS"
RESOURCES_DIR="$APP_PATH/Contents/Resources"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

source_files=("${(@f)$(rg --files "$ROOT_DIR/ScreenRecordingLite" | rg '\.swift$' | sort)}")
xcrun swiftc \
    -O \
    -whole-module-optimization \
    -default-isolation MainActor \
    -sdk "$(xcrun --show-sdk-path)" \
    -module-name ScreenRecordingLite \
    -o "$MACOS_DIR/Screen Recording Lite" \
    "${source_files[@]}" \
    -framework SwiftUI \
    -framework AppKit \
    -framework AVFoundation \
    -framework ScreenCaptureKit \
    -framework CoreImage \
    -framework UniformTypeIdentifiers

cp "$ROOT_DIR/resources/ManualInfo.plist" "$APP_PATH/Contents/Info.plist"

if xcrun --find actool >/dev/null 2>&1; then
    xcrun actool \
        --compile "$RESOURCES_DIR" \
        --platform macosx \
        --minimum-deployment-target 26.2 \
        --app-icon AppIcon \
        --accent-color AccentColor \
        "$ROOT_DIR/ScreenRecordingLite/Assets.xcassets" >/dev/null
fi

codesign --force --deep --sign - "$APP_PATH" >/dev/null 2>&1 || true
echo "$APP_PATH"
