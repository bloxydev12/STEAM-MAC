bash
#!/bin/bash
set -e

echo "=========================================="
echo "  Official Steam Mac Installer"
echo "=========================================="

# =========================
# CHECK MACOS
# =========================

if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: Steam installer requires macOS."
    exit 1
fi

# =========================
# CONFIGURATION
# =========================

INSTALL_DIR="$HOME/Applications"
FINAL_APP_PATH="$INSTALL_DIR/sm.app"

DMG="/tmp/SteamInstaller.dmg"
MOUNT_POINT="/tmp/SteamMount"
TEMP_APP="$INSTALL_DIR/sm-install-temp.app"

DOWNLOAD_URL="https://cdn.cloudflare.steamstatic.com/client/installer/steam.dmg"

mkdir -p "$INSTALL_DIR"

# =========================
# CLEANUP HANDLER
# =========================

cleanup() {
    hdiutil detach "$MOUNT_POINT" -quiet 2>/dev/null || true
    rm -rf "$DMG" "$MOUNT_POINT" "$TEMP_APP"
}

trap cleanup EXIT

# =========================
# CLEAN OLD FILES
# =========================

echo ""
echo "Cleaning temporary files..."

rm -rf "$DMG" "$MOUNT_POINT" "$TEMP_APP"

# =========================
# DOWNLOAD
# =========================

echo ""
echo "Downloading Steam from Valve's CDN..."

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" \
    -o "$DMG"

if [ ! -s "$DMG" ]; then
    echo "ERROR: Steam download is empty."
    exit 1
fi

# =========================
# VALIDATE DISK IMAGE
# =========================

echo ""
echo "Checking downloaded Steam image..."

if ! hdiutil imageinfo "$DMG" >/dev/null 2>&1; then
    echo "ERROR: Invalid Steam disk image."
    file "$DMG"
    exit 1
fi

echo "Steam disk image recognized successfully."

# =========================
# MOUNT
# =========================

echo ""
echo "Mounting Steam installer..."

mkdir -p "$MOUNT_POINT"

if ! hdiutil attach "$DMG" \
    -readonly \
    -nobrowse \
    -mountpoint "$MOUNT_POINT"; then

    echo "ERROR: Could not mount Steam installer."
    exit 1
fi

# =========================
# FIND STEAM.APP
# =========================

echo ""
echo "Searching for Steam.app..."

APP=""

while IFS= read -r -d '' CANDIDATE; do
    if [ -f "$CANDIDATE/Contents/Info.plist" ]; then
        APP="$CANDIDATE"
        break
    fi
done < <(find "$MOUNT_POINT" -maxdepth 4 -type d -name "Steam.app" -print0)

if [ -z "$APP" ]; then
    echo "ERROR: Steam.app not found."
    find "$MOUNT_POINT" -maxdepth 4 -print
    exit 1
fi

echo "Found: $APP"

# =========================
# READ APP INFORMATION
# =========================

PLIST="$APP/Contents/Info.plist"

STEAM_VERSION=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleVersion" "$PLIST" 2>/dev/null || true
)

ORIGINAL_EXECUTABLE=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST" 2>/dev/null || true
)

ORIGINAL_BUNDLE_ID=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" "$PLIST" 2>/dev/null || true
)

echo ""
echo "Steam version: ${STEAM_VERSION:-Unknown}"
echo "Executable: ${ORIGINAL_EXECUTABLE:-Unknown}"
echo "Bundle ID: ${ORIGINAL_BUNDLE_ID:-Unknown}"

# =========================
# VERIFY EXECUTABLE
# =========================

if [ -z "$ORIGINAL_EXECUTABLE" ] ||
   [ ! -f "$APP/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then

    echo "ERROR: Steam executable missing."
    exit 1
fi

echo "Steam executable verified."

# =========================
# COPY APPLICATION
# =========================

echo ""
echo "Preserving original Steam application..."
echo "Preserving executable..."
echo "Preserving frameworks..."
echo "Preserving bundle identifier..."
echo "Preserving original signature..."

ditto "$APP" "$TEMP_APP"

if [ ! -f "$TEMP_APP/Contents/Info.plist" ]; then
    echo "ERROR: Application copy failed."
    exit 1
fi

if [ ! -f "$TEMP_APP/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: Executable missing after copying."
    exit 1
fi

# =========================
# VERIFY SIGNATURE
# =========================

echo ""
echo "Verifying Steam application signature..."

if ! codesign --verify --deep --strict --verbose=2 "$TEMP_APP"; then
    echo "ERROR: Steam signature verification failed."
    exit 1
fi

echo "Steam signature verified."

# =========================
# INSTALL
# =========================

echo ""
echo "Installing as sm.app..."

rm -rf "$FINAL_APP_PATH"
mv "$TEMP_APP" "$FINAL_APP_PATH"

echo "Installation successful."

# =========================
# UNMOUNT
# =========================

echo ""
echo "Unmounting Steam installer..."

hdiutil detach "$MOUNT_POINT" -quiet

# =========================
# CREATE LAUNCHER
# =========================

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/bin/bash
open "$HOME/Applications/sm.app"
LAUNCHER_EOF

chmod +x "$LAUNCHER"

echo "Created launcher: $LAUNCHER"

# =========================
# CLEANUP
# =========================

rm -rf "$DMG" "$MOUNT_POINT"

# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Launching Steam..."
echo "=========================================="

open "$FINAL_APP_PATH"

echo ""
echo "Launch requested!"
echo "Installed: $FINAL_APP_PATH"
echo "Launcher: $LAUNCHER"

echo ""
echo "=========================================="
echo "  Installation Complete!"
echo "=========================================="

exit 0
