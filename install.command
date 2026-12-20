#!/bin/bash
set -Eeuo pipefail

echo "=========================================="
echo "       Steam Mac Installer"
echo "=========================================="

INSTALL_DIR="$HOME/Applications"
FINAL_APP="$INSTALL_DIR/sm.app"
TEMP_APP="$INSTALL_DIR/sm-install-temp.app"

ZIP="/tmp/Steam.zip"
EXTRACT="/tmp/SteamExtract"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/q4orvsqq0x455f6q51pdt/Steam.app.zip?rlkey=80mfedn4pdna8skpovn1zcp10&st=n6x0cnyg&dl=1"

mkdir -p "$INSTALL_DIR"

# =========================
# ERROR HANDLER
# =========================

trap 'echo "ERROR at line $LINENO"; read -r -p "Press Enter to exit..."' ERR

# =========================
# DOWNLOAD
# =========================

echo "Downloading Steam..."

rm -rf "$ZIP" "$EXTRACT" "$TEMP_APP"

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" -o "$ZIP"

if ! file "$ZIP" | grep -q "Zip archive data"; then
    echo "ERROR: Invalid ZIP"
    exit 1
fi

# =========================
# EXTRACT
# =========================

echo "Extracting Steam..."

mkdir -p "$EXTRACT"
ditto -x -k "$ZIP" "$EXTRACT"

APP="$EXTRACT/Steam.app"
PLIST="$APP/Contents/Info.plist"
MACOS="$APP/Contents/MacOS"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Steam.app not found"
    exit 1
fi

# =========================
# READ ORIGINAL EXECUTABLE
# =========================

ORIGINAL_EXECUTABLE=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST"
)

echo "Original executable: $ORIGINAL_EXECUTABLE"

if [ ! -f "$MACOS/$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: Original executable missing"
    exit 1
fi

# =========================
# PRESERVE ORIGINAL APPLICATION
# =========================

echo "Copying Steam..."

ditto "$APP" "$TEMP_APP"

# =========================
# INSTALL
# =========================

echo "Installing as sm.app..."

rm -rf "$FINAL_APP"
mv "$TEMP_APP" "$FINAL_APP"

# Preserve original Steam executable and metadata.
# Do not rename or modify signed executable contents.

# =========================
# CREATE SM LAUNCHER
# =========================

echo "Creating sm launcher..."

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/bin/bash

APP="$HOME/Applications/sm.app"
PLIST="$APP/Contents/Info.plist"

EXECUTABLE=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST"
) || exit 1

BINARY="$APP/Contents/MacOS/$EXECUTABLE"

if [ ! -f "$BINARY" ]; then
    echo "Steam executable missing: $BINARY"
    exit 1
fi

exec open "$APP"
LAUNCHER_EOF

chmod +x "$LAUNCHER"

# =========================
# VERIFY
# =========================

echo "Verifying installation..."

test -f "$FINAL_APP/Contents/Info.plist"
test -f "$FINAL_APP/Contents/MacOS/$ORIGINAL_EXECUTABLE"

# =========================
# CLEANUP
# =========================

rm -rf "$ZIP" "$EXTRACT"

echo ""
echo "=========================================="
echo "       INSTALLATION COMPLETE"
echo "=========================================="

echo "Installed: $FINAL_APP"
echo "Launcher: $LAUNCHER"

echo ""
echo "Launching Steam..."

open "$FINAL_APP"

echo ""
echo "Done!"
