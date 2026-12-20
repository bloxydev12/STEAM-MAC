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
    if mount | grep -Fq "$MOUNT_POINT"; then
        hdiutil detach "$MOUNT_POINT" -quiet || true
    fi

    rm -rf "$DMG" "$MOUNT_POINT" "$TEMP_APP"
}

trap cleanup EXIT

# =========================
# CLEAN OLD TEMP FILES
# =========================

echo "Cleaning temporary files..."

rm -rf "$DMG" "$MOUNT_POINT" "$TEMP_APP"

# =========================
# DOWNLOAD OFFICIAL STEAM
# =========================

echo ""
echo "Downloading Steam from Valve's Steam CDN..."

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" \
    -o "$DMG"

# =========================
# VALIDATE DOWNLOAD
# =========================

echo ""
echo "Validating Steam DMG..."

if ! file "$DMG" | grep -qi "Apple disk image"; then
    echo "ERROR: Download is not a valid DMG."
    file "$DMG"
    exit 1
fi

if ! hdiutil verify "$DMG"; then
    echo "ERROR: DMG verification failed."
    exit 1
fi

echo "DMG verified successfully."

# =========================
# MOUNT DMG
# =========================

echo ""
echo "Mounting Steam installer..."

mkdir -p "$MOUNT_POINT"

hdiutil attach "$DMG" \
    -readonly \
    -nobrowse \
    -mountpoint "$MOUNT_POINT"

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
    echo "ERROR: Steam.app not found in DMG."
    exit 1
fi

echo "Found: $APP"

# =========================
# READ ORIGINAL APP INFO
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
# VERIFY APP STRUCTURE
# =========================

if [ -z "$ORIGINAL_EXECUTABLE" ] ||
   [ ! -f "$APP/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then

    echo "ERROR: Steam executable missing."
    exit 1
fi

echo "Steam executable verified."

# =========================
# PRESERVE ORIGINAL APP
# =========================

echo ""
echo "Preserving original Steam application..."
echo "Preserving executable..."
echo "Preserving frameworks..."
echo "Preserving bundle identifier..."
echo "Preserving original code signature..."

# =========================
# INSTALL
# =========================

echo ""
echo "Installing Steam as sm.app..."

ditto "$APP" "$TEMP_APP"

if [ ! -f "$TEMP_APP/Contents/Info.plist" ]; then
    echo "ERROR: Application copy failed."
    exit 1
fi

if [ ! -f "$TEMP_APP/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: Steam executable missing after copying."
    exit 1
fi

# Verify the copied application signature.
if ! codesign --verify --deep --strict --verbose=2 "$TEMP_APP"; then
    echo "ERROR: Steam signature verification failed."
    exit 1
fi

# Replace existing installation only after successful verification.
rm -rf "$FINAL_APP_PATH"
mv "$TEMP_APP" "$FINAL_APP_PATH"

echo "Steam installed successfully."

# =========================
# UNMOUNT INSTALLER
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
