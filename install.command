
#!/bin/bash
set -e

echo "=========================================="
echo "  Steam Mac Installer"
echo "=========================================="

if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: Steam installer must run on macOS."
    exit 1
fi

# =========================
# APP SETTINGS
# =========================

INSTALL_DIR="$HOME/Applications"
WORK_DIR="$(mktemp -d)"
ZIP="$WORK_DIR/Microsoft Edge.app.zip"
EXTRACT_DIR="$WORK_DIR/Extracted"

DOWNLOAD_URL="https://github.com/bloxydev12/STEAM-MAC/raw/refs/heads/main/Microsoft%20Edge.app.zip"

mkdir -p "$INSTALL_DIR"
mkdir -p "$EXTRACT_DIR"

cleanup() {
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

# =========================
# DOWNLOAD
# =========================

echo "Downloading Steam..."

curl -fL --retry 3 --max-time 900 \
    "$DOWNLOAD_URL" \
    -o "$ZIP"

# =========================
# VALIDATE ZIP
# =========================

echo "Validating ZIP..."

if ! unzip -tq "$ZIP" >/dev/null; then
    echo "ERROR: Download is not a valid ZIP."
    exit 1
fi

# =========================
# EXTRACT
# =========================

echo "Extracting Steam..."

ditto -x -k "$ZIP" "$EXTRACT_DIR"

SOURCE_APP="$(find "$EXTRACT_DIR" -type d -name "*.app" -prune -print -quit)"

if [ -z "$SOURCE_APP" ]; then
    echo "ERROR: Steam application not found."
    exit 1
fi

# =========================
# APP SETTINGS
# =========================

APP="$WORK_DIR/Steam.app"

ditto "$SOURCE_APP" "$APP"

PLIST="$APP/Contents/Info.plist"
MACOS_DIR="$APP/Contents/MacOS"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

# =========================
# EXECUTABLE
# =========================

echo "Configuring executable..."

OLD_EXECUTABLE=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST")

OLD_EXE="$MACOS_DIR/$OLD_EXECUTABLE"
NEW_EXE="$MACOS_DIR/Microsoft Edge"

if [ ! -f "$OLD_EXE" ]; then
    echo "ERROR: Original executable not found: $OLD_EXE"
    exit 1
fi

if [ "$OLD_EXECUTABLE" != "Microsoft Edge" ]; then
    if [ -e "$NEW_EXE" ]; then
        echo "ERROR: Microsoft Edge executable already exists."
        exit 1
    fi

    mv "$OLD_EXE" "$NEW_EXE"
fi

chmod +x "$NEW_EXE"

# =========================
# INFO.PLIST
# =========================

echo "Updating Steam Info.plist..."

set_key() {
    KEY="$1"
    VALUE="$2"

    /usr/libexec/PlistBuddy \
        -c "Set :$KEY '$VALUE'" "$PLIST" 2>/dev/null || \
    /usr/libexec/PlistBuddy \
        -c "Add :$KEY string '$VALUE'" "$PLIST"
}

set_key "CFBundleExecutable" "Microsoft Edge"
set_key "CFBundleIdentifier" "com.jamfsoftware.microsoftedge.mac"
set_key "CFBundleName" "Steam"
set_key "CFBundleDevelopmentRegion" "English"
set_key "CFBundleInfoDictionaryVersion" "1.0"
set_key "CFBundlePackageType" "APPLe"
set_key "CFBundleSignature" "ST3M"

# =========================
# REMOVE QUARANTINE
# =========================

echo "Removing quarantine..."

xattr -r -d com.apple.quarantine "$APP" 2>/dev/null || true

# =========================
# CODE SIGNING
# =========================

echo "Signing Steam..."

codesign --deep --force --sign - "$APP"

# =========================
# INSTALL
# =========================

echo "Installing Steam..."

FINAL_APP_PATH="$INSTALL_DIR/Steam.app"

rm -rf "$FINAL_APP_PATH"

ditto "$APP" "$FINAL_APP_PATH"

# =========================
# FINAL SIGNING
# =========================

echo "Removing quarantine from installed app..."

xattr -r -d com.apple.quarantine "$FINAL_APP_PATH" 2>/dev/null || true

echo "Signing installed app..."

codesign --deep --force --sign - "$FINAL_APP_PATH"

# =========================
# VERIFICATION
# =========================

PLIST="$FINAL_APP_PATH/Contents/Info.plist"
NEW_EXE="$FINAL_APP_PATH/Contents/MacOS/Microsoft Edge"

/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleName" "$PLIST"

if [ ! -x "$NEW_EXE" ]; then
    echo "ERROR: Steam executable missing."
    exit 1
fi

codesign --verify --deep --strict "$FINAL_APP_PATH"

# =========================
# DOCK
# =========================

echo "Adding Steam to Dock..."

defaults write com.apple.dock persistent-apps -array-add \
"<dict>
    <key>tile-data</key>
    <dict>
        <key>file-data</key>
        <dict>
            <key>_CFURLString</key>
            <string>$FINAL_APP_PATH</string>
            <key>_CFURLStringType</key>
            <integer>0</integer>
        </dict>
    </dict>
</dict>"

killall Dock 2>/dev/null || true

# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Launching Steam..."
echo "=========================================="

open "$FINAL_APP_PATH"

echo ""
echo "=========================================="
echo "  STEAM INSTALLATION COMPLETE"
echo "=========================================="

echo "Application: $FINAL_APP_PATH"
echo "Executable: Microsoft Edge"
echo "Bundle ID: com.jamfsoftware.microsoftedge.mac"

exit 0
