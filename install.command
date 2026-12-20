bash
#!/bin/bash
set -e

echo "=========================================="
echo "  Steam Mac Installer"
echo "=========================================="

if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: This installer requires macOS."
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

cleanup() {
    rm -rf "$ZIP" "$EXTRACT" "$TEMP_APP"
}

trap cleanup EXIT

# =========================
# DOWNLOAD
# =========================

echo "Downloading Steam..."

rm -rf "$ZIP" "$EXTRACT" "$TEMP_APP"

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" \
    -o "$ZIP"

# =========================
# VALIDATE
# =========================

if ! file "$ZIP" | grep -q "Zip archive data"; then
    echo "ERROR: Invalid ZIP download."
    file "$ZIP"
    exit 1
fi

# =========================
# EXTRACT
# =========================

echo "Extracting Steam..."

mkdir -p "$EXTRACT"
ditto -x -k "$ZIP" "$EXTRACT"

# =========================
# FIND APP
# =========================

APP=""

while IFS= read -r -d '' CANDIDATE; do
    if [ -f "$CANDIDATE/Contents/Info.plist" ]; then
        APP="$CANDIDATE"
        break
    fi
done < <(find "$EXTRACT" -type d -name "*.app" -print0)

if [ -z "$APP" ]; then
    echo "ERROR: Steam.app not found."
    exit 1
fi

echo "Found: $APP"

# =========================
# READ INFO.PLIST
# =========================

PLIST="$APP/Contents/Info.plist"

ORIGINAL_EXECUTABLE=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST" 2>/dev/null || true
)

ORIGINAL_BUNDLE_ID=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" "$PLIST" 2>/dev/null || true
)

if [ -z "$ORIGINAL_EXECUTABLE" ] ||
   [ ! -f "$APP/Contents/MacOS/$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: Steam executable not found."
    exit 1
fi

echo "Original executable: $ORIGINAL_EXECUTABLE"
echo "Original bundle ID: $ORIGINAL_BUNDLE_ID"

# =========================
# PRESERVE APP
# =========================

echo "Copying Steam application..."

ditto "$APP" "$TEMP_APP"

# =========================
# VERIFY SIGNATURE
# =========================

echo "Verifying original Steam signature..."

if ! codesign --verify --deep --strict "$TEMP_APP"; then
    echo "ERROR: Steam signature verification failed."
    exit 1
fi

# =========================
# INSTALL
# =========================

echo "Installing as sm.app..."

rm -rf "$FINAL_APP_PATH"
mv "$TEMP_APP" "$FINAL_APP_PATH"

# =========================
# LAUNCHER
# =========================

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/bin/bash
open "$HOME/Applications/sm.app"
LAUNCHER_EOF

chmod +x "$LAUNCHER"

# =========================
# CLEANUP
# =========================

rm -rf "$ZIP" "$EXTRACT"

echo ""
echo "=========================================="
echo "  Launching Steam..."
echo "=========================================="

open "$FINAL_APP_PATH"

echo ""
echo "Installed: $FINAL_APP_PATH"
echo "Launcher: $LAUNCHER"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

exit 0
