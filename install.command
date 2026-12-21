
#!/bin/bash
# ==========================================
# SM - Steam macOS Installer
# ==========================================

export LC_ALL=C

DOWNLOAD_URL="https://cdn.fastly.steamstatic.com/client/installer/steam.dmg"

APP_NAME="sm"
INSTALL_DIR="$HOME/Applications"
FINAL_PATH="$INSTALL_DIR/${APP_NAME}.app"

TEMP_DIR="/tmp/sm_install_$$"
LAUNCHER="$INSTALL_DIR/launch_sm"

set -e

# ==========================================
# GENERATE RANDOM BUNDLE ID
# ==========================================

RANDOM_PART1=$(cat /dev/urandom | tr -dc 'a-z0-9' | head -c 3)
RANDOM_PART2=$(cat /dev/urandom | tr -dc 'a-z0-9' | head -c 3)

BUNDLE_ID="bloxydev.${RANDOM_PART1}.${RANDOM_PART2}"

echo "Generated Bundle ID: $BUNDLE_ID"

# ==========================================
# CREATE DIRECTORIES
# ==========================================

mkdir -p "$INSTALL_DIR"
mkdir -p "$TEMP_DIR/mount"

cleanup() {
    hdiutil detach "$TEMP_DIR/mount" -quiet 2>/dev/null || true
    rm -rf "$TEMP_DIR"
}

trap cleanup EXIT

# ==========================================
# DOWNLOAD STEAM
# ==========================================

echo "Downloading Steam..."

curl -fL "$DOWNLOAD_URL" -o "$TEMP_DIR/steam.dmg"

# ==========================================
# MOUNT STEAM DMG
# ==========================================

echo "Mounting Steam DMG..."

hdiutil attach "$TEMP_DIR/steam.dmg" \
    -mountpoint "$TEMP_DIR/mount" \
    -nobrowse -quiet

APP_PATH=$(find "$TEMP_DIR/mount" -maxdepth 3 \
    -name "Steam.app" -print -quit)

if [ -z "$APP_PATH" ]; then
    echo "ERROR: Steam.app not found!"
    exit 1
fi

# ==========================================
# COPY APPLICATION
# ==========================================

echo "Copying Steam as sm.app..."

STAGING="$TEMP_DIR/sm.app"

ditto "$APP_PATH" "$STAGING"

# ==========================================
# RENAME EXECUTABLE
# ==========================================

echo "Renaming steam_osx to sm..."

MACOS_DIR="$STAGING/Contents/MacOS"

if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "ERROR: steam_osx executable not found!"
    exit 1
fi

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/sm"

chmod +x "$MACOS_DIR/sm"

# ==========================================
# MODIFY INFO.PLIST
# ==========================================

echo "Updating Info.plist..."

PLIST="$STAGING/Contents/Info.plist"

/usr/libexec/PlistBuddy \
    -c "Set :CFBundleExecutable sm" "$PLIST"

/usr/libexec/PlistBuddy \
    -c "Set :CFBundleIdentifier $BUNDLE_ID" "$PLIST"

# ==========================================
# INSTALL APPLICATION
# ==========================================

echo "Installing sm.app..."

BACKUP="$TEMP_DIR/sm_backup.app"

if [ -d "$FINAL_PATH" ]; then
    mv "$FINAL_PATH" "$BACKUP"
fi

if ! mv "$STAGING" "$FINAL_PATH"; then
    if [ -d "$BACKUP" ]; then
        mv "$BACKUP" "$FINAL_PATH"
    fi
    echo "ERROR: Installation failed!"
    exit 1
fi

# ==========================================
# CLEANUP TEMPORARY FILES
# ==========================================

cleanup
trap - EXIT

echo "Temporary files removed."

# ==========================================
# CREATE LAUNCHER
# ==========================================

echo "Creating launcher..."

cat > "$LAUNCHER" <<EOF
#!/bin/bash
open "$FINAL_PATH"
EOF

chmod +x "$LAUNCHER"

# ==========================================
# VERIFY INSTALLATION
# ==========================================

echo "Verifying installation..."

if [ ! -d "$FINAL_PATH/Contents" ]; then
    echo "ERROR: Application installation failed!"
    exit 1
fi

if [ ! -x "$FINAL_PATH/Contents/MacOS/sm" ]; then
    echo "ERROR: Executable verification failed!"
    exit 1
fi

INSTALLED_ID=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" \
    "$FINAL_PATH/Contents/Info.plist")

INSTALLED_EXEC=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" \
    "$FINAL_PATH/Contents/Info.plist")

# ==========================================
# REMOVE QUARANTINE ATTRIBUTE
# ==========================================

echo "Removing macOS quarantine attribute..."

xattr -r -d com.apple.quarantine "$FINAL_PATH" 2>/dev/null || true

# ==========================================
# APPLY AD-HOC CODE SIGNATURE
# ==========================================

echo "Applying ad-hoc code signature..."

codesign --deep --force --sign - "$FINAL_PATH"

# ==========================================
# SUCCESS
# ==========================================

echo ""
echo "=========================================="
echo "       SM SUCCESSFULLY INSTALLED!"
echo "=========================================="
echo "App:        $FINAL_PATH"
echo "Executable: $INSTALLED_EXEC"
echo "Bundle ID:  $INSTALLED_ID"
echo "Launcher:   $LAUNCHER"
echo "=========================================="

# ==========================================
# LAUNCH SM
# ==========================================

open "$FINAL_PATH"
