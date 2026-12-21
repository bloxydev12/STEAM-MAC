
#!/bin/bash
# ==========================================
# SM - Steam macOS Installer
# ==========================================

DOWNLOAD_URL="https://cdn.fastly.steamstatic.com/client/installer/steam.dmg"
APP_NAME="sm"
INSTALL_DIR="$HOME/Applications"
TEMP_DIR="/tmp/sm_install_$$"
FINAL_PATH="$INSTALL_DIR/${APP_NAME}.app"
LOG_FILE="/tmp/sm.log"

set -e

mkdir -p "$INSTALL_DIR"
mkdir -p "$TEMP_DIR" "$TEMP_DIR/mount"

cleanup() {
    hdiutil detach "$TEMP_DIR/mount" -quiet 2>/dev/null || true
    rm -rf "$TEMP_DIR"
}

trap cleanup EXIT

echo "Downloading Steam..."
curl -fL "$DOWNLOAD_URL" -o "$TEMP_DIR/steam.dmg"

echo "Mounting Steam DMG..."
hdiutil attach "$TEMP_DIR/steam.dmg" \
    -mountpoint "$TEMP_DIR/mount" \
    -nobrowse -quiet

APP_PATH=$(find "$TEMP_DIR/mount" -maxdepth 3 \
    -name "Steam.app" -print -quit)

if [ -z "$APP_PATH" ]; then
    echo "Steam.app not found!"
    exit 1
fi

echo "Copying Steam as sm.app..."

STAGING="$TEMP_DIR/sm.app"
ditto "$APP_PATH" "$STAGING"

# ==========================================
# Rename macOS executable
# ==========================================

echo "Renaming steam_osx to sm..."

MACOS_DIR="$STAGING/Contents/MacOS"

if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "steam_osx executable not found!"
    exit 1
fi

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/sm"

chmod +x "$MACOS_DIR/sm"

# ==========================================
# Modify Info.plist
# ==========================================

echo "Updating Info.plist..."

PLIST="$STAGING/Contents/Info.plist"

/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable sm" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier sm" "$PLIST"

# ==========================================
# Install application
# ==========================================

echo "Installing sm.app..."

rm -rf "$FINAL_PATH"
mv "$STAGING" "$FINAL_PATH"

cleanup
trap - EXIT

echo "Installed: $FINAL_PATH"

# ==========================================
# Create launcher
# ==========================================

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<EOF
#!/bin/bash
open "$FINAL_PATH"
EOF

chmod +x "$LAUNCHER"

echo "Launcher created: $LAUNCHER"

# ==========================================
# Verify installation
# ==========================================

if [ ! -d "$FINAL_PATH/Contents" ]; then
    echo "Installation verification failed!"
    exit 1
fi

EXECUTABLE="$FINAL_PATH/Contents/MacOS/sm"

if [ ! -x "$EXECUTABLE" ]; then
    echo "Executable verification failed!"
    exit 1
fi

BUNDLE_ID=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" \
    "$FINAL_PATH/Contents/Info.plist")

BUNDLE_EXEC=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" \
    "$FINAL_PATH/Contents/Info.plist")

echo "Bundle Identifier: $BUNDLE_ID"
echo "Bundle Executable: $BUNDLE_EXEC"

echo "=========================================="
echo "SM successfully installed!"
echo "App: $FINAL_PATH"
echo "Executable: sm"
echo "Bundle ID: sm"
echo "Launcher: $LAUNCHER"
echo "=========================================="

open "$FINAL_PATH"

