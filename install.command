bash
#!/bin/bash
set -Ee

echo "=========================================="
echo "  Steam Mac Installer"
echo "=========================================="

# =========================
# CHECK MACOS
# =========================

if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: Steam installer requires macOS."
    read -p "Press Enter to exit..."
    exit 1
fi

# =========================
# CONFIGURATION
# =========================

INSTALL_DIR="$HOME/Applications"
FINAL_APP_PATH="$INSTALL_DIR/sm.app"

ZIP="/tmp/Steam.zip"
EXTRACT="/tmp/SteamExtract"
TEMP_APP="$INSTALL_DIR/sm-install-temp.app"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/q4orvsqq0x455f6q51pdt/Steam.app.zip?rlkey=80mfedn4pdna8skpovn1zcp10&st=n6x0cnyg&dl=1"

mkdir -p "$INSTALL_DIR"

# =========================
# ERROR HANDLER
# =========================

handle_error() {
    echo ""
    echo "=========================================="
    echo "  INSTALLATION FAILED"
    echo "=========================================="
    echo "Error occurred at line: $1"
    echo "Check the messages above."
    read -p "Press Enter to exit..."
    exit 1
}

trap 'handle_error $LINENO' ERR

# =========================
# CLEAN OLD TEMP FILES
# =========================

echo ""
echo "Cleaning old temporary files..."

rm -rf "$ZIP" "$EXTRACT" "$TEMP_APP"

# =========================
# DOWNLOAD
# =========================

echo ""
echo "Downloading Steam..."

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" \
    -o "$ZIP"

if [ ! -s "$ZIP" ]; then
    echo "ERROR: Download is empty."
    exit 1
fi

echo "Download completed."

# =========================
# VALIDATE ZIP
# =========================

echo ""
echo "Validating ZIP..."

if ! file "$ZIP" | grep -q "Zip archive data"; then
    echo "ERROR: Invalid ZIP archive."
    file "$ZIP"
    exit 1
fi

echo "ZIP validated."

# =========================
# EXTRACT
# =========================

echo ""
echo "Extracting Steam..."

mkdir -p "$EXTRACT"

ditto -x -k "$ZIP" "$EXTRACT"

# =========================
# FIND STEAM.APP
# =========================

APP="$EXTRACT/Steam.app"

if [ ! -f "$APP/Contents/Info.plist" ]; then
    echo "ERROR: Steam.app not found."

    find "$EXTRACT" -maxdepth 4 -print

    exit 1
fi

echo "Found Steam.app."

# =========================
# READ INFO.PLIST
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
    ls -la "$APP/Contents/MacOS"
    exit 1
fi

echo "Steam executable verified."

# =========================
# COPY APPLICATION
# =========================

echo ""
echo "Copying Steam application..."

ditto "$APP" "$TEMP_APP"

if [ ! -f "$TEMP_APP/Contents/Info.plist" ]; then
    echo "ERROR: Application copy failed."
    exit 1
fi

if [ ! -f "$TEMP_APP/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: Executable missing after copy."
    exit 1
fi

echo "Application copied successfully."

# =========================
# INSTALL
# =========================

echo ""
echo "Installing as sm.app..."

rm -rf "$FINAL_APP_PATH"

mv "$TEMP_APP" "$FINAL_APP_PATH"

# =========================
# VERIFY INSTALLATION
# =========================

echo ""
echo "Verifying installation..."

if [ ! -d "$FINAL_APP_PATH" ]; then
    echo "ERROR: sm.app was not installed."
    exit 1
fi

if [ ! -f "$FINAL_APP_PATH/Contents/Info.plist" ]; then
    echo "ERROR: Installed Info.plist missing."
    exit 1
fi

if [ ! -f "$FINAL_APP_PATH/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: Installed executable missing."
    exit 1
fi

echo "Steam installation verified."

# =========================
# CREATE LAUNCHER
# =========================

echo ""
echo "Creating Steam launcher..."

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/bin/bash
open "$HOME/Applications/sm.app"
LAUNCHER_EOF

chmod +x "$LAUNCHER"

echo "Launcher created."

# =========================
# CLEANUP
# =========================

echo ""
echo "Removing temporary installer files..."

rm -rf "$ZIP" "$EXTRACT"

# =========================
# FINAL VERIFICATION
# =========================

echo ""
echo "Checking final installation..."

if [ ! -d "$FINAL_APP_PATH" ]; then
    echo "ERROR: sm.app disappeared after cleanup."
    exit 1
fi

if [ ! -f "$FINAL_APP_PATH/Contents/Info.plist" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

echo "Application exists:"
ls -ld "$FINAL_APP_PATH"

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
echo "  INSTALLATION SUCCESSFUL"
echo "=========================================="

echo "Application: $FINAL_APP_PATH"
echo "Launcher: $LAUNCHER"
echo "Version: ${STEAM_VERSION:-Unknown}"

echo ""
read -p "Installation finished. Press Enter to close..."

exit 0
