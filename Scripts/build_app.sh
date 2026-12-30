#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="猪培根桌宠"
BUNDLE_ID="com.applepiglab.baconpig.mac"
VERSION="1.0.3"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/${APP_NAME}.app"
DMG_PATH="$DIST_DIR/BaconPig-V${VERSION}-macOS-arm64.dmg"

cd "$ROOT_DIR"

if [[ ! -f "$ROOT_DIR/Resources/assets/manifest.json" || ! -f "$ROOT_DIR/Resources/AppIcon.icns" ]]; then
  echo "==> Local assets not found; running Scripts/prepare_assets.py..."
  python3 "$ROOT_DIR/Scripts/prepare_assets.py"
fi

echo "==> Building Swift release binary..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/BaconPigMac"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "ERROR: Built binary not found at $BIN_PATH"
  exit 1
fi

echo "==> Assembling ${APP_NAME}.app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/BaconPigMac"
chmod +x "$APP_BUNDLE/Contents/MacOS/BaconPigMac"

cp -R "$ROOT_DIR/Resources/assets" "$APP_BUNDLE/Contents/Resources/assets"
cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
cp "$ROOT_DIR/Resources/menubar_icon.png" "$APP_BUNDLE/Contents/Resources/menubar_icon.png"

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>BaconPigMac</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>103</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "==> Ad-hoc code signing ${APP_NAME}.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Creating DMG installer at $DMG_PATH..."
rm -f "$DMG_PATH"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
cp -R "$APP_BUNDLE" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "${APP_NAME} V${VERSION}" -srcfolder "$STAGING" -ov -format UDZO "$DMG_PATH"

echo "==> Build complete!"
echo "    App: $APP_BUNDLE"
echo "    DMG: $DMG_PATH"
