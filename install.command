
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- CHECK MACOS ---
if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: This installer requires macOS."
    exit 1
fi

# --- APP SETTINGS ---
INSTALL_DIR="$HOME/Applications"
WORK_DIR="/tmp/SteamEdgeExtract"
ZIP="/tmp/SteamEdge.zip"

APP_NAME="Microsoft Edge"
APP_ID="com.jamfsoftware.microsoftedge.mac"

DOWNLOAD_URL="https://github.com/bloxydev12/STEAM-MAC/raw/refs/heads/main/Steam.app.zip"

# --- CLEAN ---
rm -rf "$INSTALL_DIR/$APP_NAME.app"
rm -rf "$WORK_DIR" "$ZIP"

mkdir -p "$WORK_DIR"

# =========================
# DOWNLOAD
# =========================

echo "Downloading application..."

curl -L --fail --show-error --progress-bar "$DOWNLOAD_URL" -o "$ZIP"

# --- VALIDATE ZIP ---
if ! file "$ZIP" | grep -q "Zip archive data"; then
    echo "ERROR: Invalid ZIP download."
    exit 1
fi

# =========================
# EXTRACTION
# =========================

echo "Extracting application..."

ditto -x -k "$ZIP" "$WORK_DIR"

APP=$(find "$WORK_DIR" -maxdepth 4 -name "Steam.app" -type d | head -n 1)

if [ -z "$APP" ]; then
    echo "ERROR: Steam.app not found."
    exit 1
fi

# --- RENAME APP ---
APP_DIR=$(dirname "$APP")
RENAMED_APP="$APP_DIR/$APP_NAME.app"

mv "$APP" "$RENAMED_APP"
APP="$RENAMED_APP"

echo "Application extracted successfully."

# =========================
# PATCH SECTION
# =========================

MACOS_DIR="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

echo "Checking application files..."

if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "ERROR: Steam executable not found."
    exit 1
fi

# --- REMOVE ORIGINAL SIGNATURE ---
echo "Removing original signature..."

codesign --remove-signature "$APP" 2>/dev/null || true

# --- RENAME EXECUTABLE ---
echo "Updating executable..."

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/$APP_NAME"

chmod +x "$MACOS_DIR/$APP_NAME"

# =========================
# INFO.PLIST
# =========================

echo "Updating application metadata..."

defaults write "$PLIST" CFBundleExecutable -string "$APP_NAME"
defaults write "$PLIST" CFBundleName -string "$APP_NAME"
defaults write "$PLIST" CFBundleDisplayName -string "$APP_NAME"
defaults write "$PLIST" CFBundleIdentifier -string "$APP_ID"

# Preserve the original category unless a legitimate
# application category is known and appropriate.

# =========================
# BREAKPAD
# =========================

echo "Processing Breakpad framework..."

BREAKPAD="$APP/Contents/Frameworks/Breakpad.framework"

if [ -d "$BREAKPAD" ]; then

    echo "Removing quarantine..."

    xattr -r -d com.apple.quarantine "$BREAKPAD" 2>/dev/null || true

    echo "Checking Breakpad bundle..."

    if plutil -lint "$BREAKPAD/Resources/Info.plist" >/dev/null 2>&1; then
        echo "Breakpad Info.plist found."
    elif plutil -lint "$BREAKPAD/Versions/A/Resources/Info.plist" >/dev/null 2>&1; then
        echo "Breakpad versioned Info.plist found."
    else
        echo "WARNING: Breakpad has no valid standard Info.plist."
    fi

else
    echo "Breakpad framework not found."
fi

# =========================
# RE-SIGN
# =========================

echo "Signing main application..."

codesign --force --sign - "$APP"

echo "Checking application signature..."

codesign --verify --strict "$APP"

# =========================
# INSTALL
# =========================

echo ""
echo "Installing $APP_NAME..."

mkdir -p "$INSTALL_DIR"

FINAL_APP_PATH="$INSTALL_DIR/$APP_NAME.app"

rm -rf "$FINAL_APP_PATH"
mv "$APP" "$FINAL_APP_PATH"

# --- REMOVE QUARANTINE ---
xattr -rd com.apple.quarantine "$FINAL_APP_PATH" 2>/dev/null || true

echo "Installed to: $FINAL_APP_PATH"

# =========================
# LAUNCHER
# =========================

echo "Creating launcher..."

LAUNCHER="$INSTALL_DIR/launch_MicrosoftEdge"

printf '#!/bin/bash\nexec "$HOME/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" "$@"\n' > "$LAUNCHER"

chmod +x "$LAUNCHER"

# =========================
# UPDATER
# =========================

UPDATER="$INSTALL_DIR/Microsoft Edge updater.command"

printf '#!/bin/bash\ncurl -fsSL "https://bloxydev12.github.io/STEAM-MAC/install.command" | bash\n' > "$UPDATER"

chmod +x "$UPDATER"

echo "Created updater: $UPDATER"

# =========================
# CLEANUP
# =========================

rm -rf "$ZIP" "$WORK_DIR"

# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Launching $APP_NAME..."
echo "=========================================="

nohup "$FINAL_APP_PATH/Contents/MacOS/$APP_NAME" \
    > /tmp/microsoftedge.log 2>&1 &

disown 2>/dev/null || true

echo "Launch requested."
echo "Logs: /tmp/microsoftedge.log"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

exit 0
