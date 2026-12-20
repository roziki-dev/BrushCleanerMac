#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Single source of truth for the app version is the VERSION file at repo root.
VERSION="${1:-$(<"$PROJECT_ROOT/VERSION")}"
# Build number is derived, not maintained: date-based so it always increases
# and works in CI's shallow checkout where git history is unavailable.
BUILD="$(date +%Y%m%d)"
DIST_DIR="$PROJECT_ROOT/dist"
APP_BUNDLE="$DIST_DIR/BrushCleanerMac.app"

# Cargo.toml cannot include external files, so keep it in sync here instead.
sed -i '' "s/^version = \".*\"/version = \"${VERSION}\"/" "$PROJECT_ROOT/Cargo.toml"

mkdir -p "$DIST_DIR"

echo "==> Building Rust cleaner-ffi static library (Release)..."
cd "$PROJECT_ROOT"
cargo build --release -p cleaner-ffi
mkdir -p "$PROJECT_ROOT/apps/macos-swiftui/Libs"
cp "$PROJECT_ROOT/target/release/libcleaner_ffi.a" "$PROJECT_ROOT/apps/macos-swiftui/Libs/libcleaner_ffi.a"

if [ ! -f "$DIST_DIR/brush-cleaner" ]; then
  echo "==> Building Rust brush-cleaner CLI (Release)..."
  cargo build --release -p cleaner-cli
  cp "$PROJECT_ROOT/target/release/brush-cleaner" "$DIST_DIR/brush-cleaner"
  chmod +x "$DIST_DIR/brush-cleaner"
fi

echo "==> Building BrushCleanerMac SwiftUI app (Release, statically linked with Rust core)..."
cd "$PROJECT_ROOT/apps/macos-swiftui"
swift build -c release

SWIFT_BIN_DIR="$(swift build -c release --show-bin-path)"
SWIFT_BIN="$SWIFT_BIN_DIR/BrushCleanerMac"
if [ ! -f "$SWIFT_BIN" ]; then
  echo "Error: Swift release binary not found at $SWIFT_BIN"
  exit 1
fi

echo "==> Packaging $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$SWIFT_BIN" "$APP_BUNDLE/Contents/MacOS/BrushCleanerMac"
chmod +x "$APP_BUNDLE/Contents/MacOS/BrushCleanerMac"

if [ -f "$DIST_DIR/brush-cleaner" ]; then
  cp "$DIST_DIR/brush-cleaner" "$APP_BUNDLE/Contents/MacOS/brush-cleaner"
  chmod +x "$APP_BUNDLE/Contents/MacOS/brush-cleaner"
fi

if [ -d "$PROJECT_ROOT/assets/Assets.xcassets" ] && command -v xcrun >/dev/null 2>&1; then
  echo "==> Compiling Assets.xcassets into Assets.car & AppIcon.icns..."
  xcrun actool "$PROJECT_ROOT/assets/Assets.xcassets" \
    --compile "$APP_BUNDLE/Contents/Resources" \
    --platform macosx \
    --minimum-deployment-target 13.0 \
    --app-icon AppIcon \
    --output-partial-info-plist "$DIST_DIR/assetcatalog_info.plist"
  rm -f "$DIST_DIR/assetcatalog_info.plist"
fi

if [ ! -f "$APP_BUNDLE/Contents/Resources/AppIcon.icns" ] && [ -f "$PROJECT_ROOT/assets/AppIcon.icns" ]; then
  cp "$PROJECT_ROOT/assets/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

if [ -f "$PROJECT_ROOT/assets/StatusBarIcon.png" ]; then
  cp "$PROJECT_ROOT/assets/StatusBarIcon.png" "$APP_BUNDLE/Contents/Resources/StatusBarIcon.png"
  cp "$PROJECT_ROOT/assets/StatusBarIcon@2x.png" "$APP_BUNDLE/Contents/Resources/StatusBarIcon@2x.png"
fi

printf "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

if [ -d "$PROJECT_ROOT/rules" ]; then
  cp -R "$PROJECT_ROOT/rules" "$APP_BUNDLE/Contents/Resources/rules"
fi

if [ -d "$PROJECT_ROOT/apps/macos-swiftui/Sources/Resources/Fonts" ]; then
  cp -R "$PROJECT_ROOT/apps/macos-swiftui/Sources/Resources/Fonts" "$APP_BUNDLE/Contents/Resources/Fonts"
fi

if [ -d "$SWIFT_BIN_DIR/BrushCleanerMac_BrushCleanerMac.bundle" ]; then
  cp -R "$SWIFT_BIN_DIR/BrushCleanerMac_BrushCleanerMac.bundle" "$APP_BUNDLE/Contents/Resources/"
fi

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>BrushCleanerMac</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIconName</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.brushcleaner.mac</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>BrushCleanerMac</string>
    <key>CFBundleDisplayName</key>
    <string>BrushCleanerMac</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD}</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "==> Ad-hoc codesigning $APP_BUNDLE..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Creating DMG image..."
DMG_STAGING="$DIST_DIR/dmg_root"
DMG_PATH="$DIST_DIR/BrushCleanerMac-${VERSION}.dmg"
rm -rf "$DMG_STAGING" "$DMG_PATH"
mkdir -p "$DMG_STAGING"

cp -R "$APP_BUNDLE" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"
if [ -f "$DIST_DIR/brush-cleaner" ]; then
  cp "$DIST_DIR/brush-cleaner" "$DMG_STAGING/"
fi

hdiutil create -volname "BrushCleanerMac" -srcfolder "$DMG_STAGING" -ov -format UDZO "$DMG_PATH"
rm -rf "$DMG_STAGING"

echo "==> Done! Packaged: $DMG_PATH"
