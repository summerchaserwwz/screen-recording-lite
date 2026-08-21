#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_FILE="$ROOT_DIR/ScreenRecordingLite.xcodeproj"
SCHEME="ScreenRecordingLite"
CONFIGURATION="Release"
BUILD_DIR="$ROOT_DIR/.build/package-derived-data"
OUTPUT_DIR="$ROOT_DIR/output"
DMG_PATH="$OUTPUT_DIR/Screen Recording Lite.dmg"

if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "错误：找不到 xcodebuild，请安装完整 Xcode。" >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR" "$ROOT_DIR/.build"

DEVELOPER_DIR_VALUE="${DEVELOPER_DIR:-$(xcode-select -p)}"
if [[ "$DEVELOPER_DIR_VALUE" == */CommandLineTools ]]; then
    echo "当前使用 Command Line Tools，改用 Swift 手工构建应用包…"
    APP_PATH="$("$ROOT_DIR/scripts/build_manual_app.sh")"
else
    echo "正在构建 Release…"
    DEVELOPER_DIR="$DEVELOPER_DIR_VALUE" xcodebuild \
        -project "$PROJECT_FILE" \
        -scheme "$SCHEME" \
        -configuration "$CONFIGURATION" \
        -sdk macosx \
        -derivedDataPath "$BUILD_DIR" \
        CODE_SIGNING_ALLOWED=NO \
        CODE_SIGNING_REQUIRED=NO \
        build

    APP_PATH="$BUILD_DIR/Build/Products/$CONFIGURATION/Screen Recording Lite.app"
    if [[ ! -d "$APP_PATH" ]]; then
        APP_PATH="$BUILD_DIR/Build/Products/$CONFIGURATION/ScreenRecordingLite.app"
    fi
fi
if [[ ! -d "$APP_PATH" ]]; then
    echo "错误：构建成功但没有找到应用包。" >&2
    exit 1
fi

STAGING_DIR="$(mktemp -d "$ROOT_DIR/.build/dmg-staging-XXXXXX")"
trap 'rm -rf "$STAGING_DIR"' EXIT

ditto "$APP_PATH" "$STAGING_DIR/$(basename "$APP_PATH")"
ln -s /Applications "$STAGING_DIR/Applications"

# 无开发者证书时使用 ad-hoc 签名，便于本机直接打开；发布公证仍需用户自己的 Apple Developer 账号。
codesign --force --deep --sign - "$STAGING_DIR/$(basename "$APP_PATH")" >/dev/null 2>&1 || true

rm -f "$DMG_PATH"
hdiutil create \
    -volname "Screen Recording Lite" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH" >/dev/null

echo "已生成：$DMG_PATH"
