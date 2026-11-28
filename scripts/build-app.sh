#!/bin/sh
set -eu

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${MEMNAP_VERSION:-0.3.2}"
ARCH="$(uname -m)"

# Auto-detect matching CommandLineTools SDK when Xcode SDK is absent
if [ -z "${SDKROOT:-}" ]; then
  if [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ]; then
    export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
  elif [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk" ]; then
    export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
  fi
fi

echo "==> Building MemNap v${VERSION} (release) with SDKROOT=${SDKROOT:-default}..."
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN_PATH="$BIN_DIR/MemNap"
APP_DIR="$ROOT_DIR/dist/MemNap.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/MemNap"
chmod +x "$MACOS_DIR/MemNap"

if [ -f "$ROOT_DIR/docs/GUIDE.md" ]; then
  cp "$ROOT_DIR/docs/GUIDE.md" "$RES_DIR/GUIDE.md"
fi

if [ -f "$ROOT_DIR/scripts/make-icon.swift" ]; then
  echo "==> Generating AppIcon.icns..."
  swift "$ROOT_DIR/scripts/make-icon.swift" "$RES_DIR/AppIcon.icns"
fi

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>MemNap</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>dev.memnap.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>MemNap</string>
    <key>CFBundleDisplayName</key>
    <string>MemNap</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>10</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "==> Ad-hoc signing dist/MemNap.app..."
codesign --force --deep --sign - "$APP_DIR"

# Create convenient CLI wrapper alongside the .app
cat > "$ROOT_DIR/dist/memnap" <<'EOF'
#!/bin/sh
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec "$SCRIPT_DIR/MemNap.app/Contents/MacOS/MemNap" --cli "$@"
EOF
chmod +x "$ROOT_DIR/dist/memnap"

# Build drag-to-Applications DMG & portable ZIP when `--package` is passed (or always build both cleanly!)
DMG_PATH="$ROOT_DIR/dist/MemNap-v${VERSION}-macos-${ARCH}.dmg"
ZIP_PATH="$ROOT_DIR/dist/MemNap-v${VERSION}-macos-${ARCH}.zip"

echo "==> Packaging ZIP ($ZIP_PATH)..."
rm -f "$ZIP_PATH"
ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$ZIP_PATH"

echo "==> Packaging DMG installer ($DMG_PATH)..."
DMG_STAGE="$(mktemp -d /tmp/memnap-dmg-stage.XXXXXX)"
trap 'rm -rf "$DMG_STAGE"' EXIT
cp -R "$APP_DIR" "$DMG_STAGE/MemNap.app"
ln -s /Applications "$DMG_STAGE/Applications"
rm -f "$DMG_PATH"
hdiutil create -volname "MemNap v${VERSION}" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null

echo "==> Built successfully:"
echo "    App: $APP_DIR"
echo "    CLI: $ROOT_DIR/dist/memnap"
echo "    DMG: $DMG_PATH"
echo "    ZIP: $ZIP_PATH"
