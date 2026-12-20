#!/bin/bash
set -Eeuo pipefail

echo "=========================================="
echo "       Steam Mac Installer"
echo "=========================================="

# =========================
# CONFIGURATION
# =========================

INSTALL_DIR="$HOME/Applications"
FINAL_APP="$INSTALL_DIR/sm.app"
TEMP_APP="$INSTALL_DIR/sm-install-temp.app"

ZIP="/tmp/Steam.zip"
EXTRACT="/tmp/SteamExtract"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/q4orvsqq0x455f6q51pdt/Steam.app.zip?rlkey=80mfedn4pdna8skpovn1zcp10&st=n6x0cnyg&dl=1"

mkdir -p "$INSTALL_DIR"

# =========================
# ERROR HANDLING
# =========================

on_error() {
    echo ""
    echo "=========================================="
    echo "INSTALLATION FAILED"
    echo "Line: $1"
    echo "=========================================="
    read -r -p "Press Enter to close..."
    exit 1
}

trap 'on_error $LINENO' ERR

# =========================
# CLEAN TEMPORARY FILES
# =========================

echo ""
echo "Cleaning temporary files..."

rm -rf "$ZIP" "$EXTRACT" "$TEMP_APP"

# =========================
# DOWNLOAD
# =========================

echo ""
echo "Downloading Steam..."

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" \
    -o "$ZIP"

# =========================
# VALIDATE ZIP
# =========================

echo ""
echo "Validating download..."

if ! file "$ZIP" | grep -q "Zip archive data"; then
    echo "ERROR: Invalid ZIP."
    exit 1
fi

unzip -tq "$ZIP"

# =========================
# EXTRACT
# =========================

echo ""
echo "Extracting Steam..."

mkdir -p "$EXTRACT"

ditto -x -k "$ZIP" "$EXTRACT"

APP="$EXTRACT/Steam.app"

if [ ! -f "$APP/Contents/Info.plist" ]; then
    echo "ERROR: Steam.app not found."
    find "$EXTRACT" -maxdepth 4 -print
    exit 1
fi

# =========================
# READ APPLICATION INFO
# =========================

PLIST="$APP/Contents/Info.plist"

EXECUTABLE=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST"
)

BUNDLE_ID=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" "$PLIST"
)

VERSION=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleVersion" "$PLIST" 2>/dev/null || echo "Unknown"
)

echo ""
echo "Steam version: $VERSION"
echo "Executable: $EXECUTABLE"
echo "Bundle ID: $BUNDLE_ID"

# =========================
# VERIFY EXECUTABLE
# =========================

if [ ! -f "$APP/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Main executable missing."
    exit 1
fi

# =========================
# CHECK ICPSERVER
# =========================

echo ""
echo "Checking Steam helper components..."

ICPSERVER=$(
    find "$APP" -iname "icpserver" -type f -print -quit
)

if [ -n "$ICPSERVER" ]; then
    echo "Found icpserver:"
    echo "$ICPSERVER"

    if file "$ICPSERVER" | grep -q "Mach-O"; then
        echo "icpserver binary detected."
    else
        echo "WARNING: icpserver is not a Mach-O executable."
    fi
else
    echo "WARNING: icpserver was not found in this archive."
fi

# =========================
# VERIFY ORIGINAL SIGNATURE
# =========================

echo ""
echo "Checking original Steam signature..."

if codesign --verify --deep --strict "$APP" 2>/dev/null; then
    echo "Steam signature verification passed."
else
    echo "WARNING: Steam signature verification did not pass."
    echo "The original application will not be modified."
fi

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

# =========================
# INSTALL
# =========================

echo ""
echo "Installing as sm.app..."

if [ -e "$FINAL_APP" ]; then
    rm -rf "$FINAL_APP"
fi

mv "$TEMP_APP" "$FINAL_APP"

# =========================
# VERIFY INSTALLATION
# =========================

echo ""
echo "Verifying installed application..."

if [ ! -d "$FINAL_APP" ]; then
    echo "ERROR: sm.app does not exist."
    exit 1
fi

if [ ! -f "$FINAL_APP/Contents/Info.plist" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

if [ ! -f "$FINAL_APP/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Steam executable missing."
    exit 1
fi

# =========================
# CREATE LAUNCHER
# =========================

echo ""
echo "Creating launcher..."

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/bin/bash
exec open "$HOME/Applications/sm.app"
LAUNCHER_EOF

chmod +x "$LAUNCHER"

# =========================
# CLEANUP
# =========================

echo ""
echo "Cleaning temporary downloads..."

rm -rf "$ZIP" "$EXTRACT"

# =========================
# FINAL CHECK
# =========================

if [ ! -d "$FINAL_APP" ]; then
    echo "ERROR: Installation disappeared."
    exit 1
fi

echo ""
echo "=========================================="
echo "       INSTALLATION COMPLETE"
echo "=========================================="

echo "Application: $FINAL_APP"
echo "Launcher: $LAUNCHER"
echo "Version: $VERSION"
echo "Executable: $EXECUTABLE"

# =========================
# LAUNCH
# =========================

echo ""
echo "Opening Steam..."

if open "$FINAL_APP"; then
    echo "Launch request sent."
else
    echo "WARNING: macOS could not launch Steam."
    echo "The application is installed, but launch failed."
    echo "Check macOS Privacy & Security for details."
fi

echo ""
read -r -p "Finished. Press Enter to close..."

exit 0
