
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- APP SETTINGS ---
APP_NAME="Microsoft Edge"
INSTALL_DIR="$HOME/Applications"
WORK_DIR="/tmp/SteamEdgeExtract"
ZIP="/tmp/SteamEdge.zip"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/30y2xfo4lk33znwck9w0l/Steam.app.zip?rlkey=j7v74sscasiw6ypmt0hokwee7&dl=1"

# --- CLEAN ---
echo "Cleaning previous installation..."

rm -rf "$INSTALL_DIR/$APP_NAME.app"
rm -rf "$WORK_DIR"
rm -f "$ZIP"

mkdir -p "$WORK_DIR"
mkdir -p "$INSTALL_DIR"

# --- DOWNLOAD ---
echo ""
echo "Downloading Steam.app.zip..."

curl -L --fail --show-error --progress-bar "$DOWNLOAD_URL" -o "$ZIP"

# --- VALIDATE ZIP ---
echo ""
echo "Validating ZIP..."

if ! unzip -tq "$ZIP" >/dev/null 2>&1; then
    echo "ERROR: Download is not a valid ZIP."
    exit 1
fi

echo "ZIP validated successfully!"

# --- EXTRACT ---
echo ""
echo "Extracting Steam.app..."

unzip -q "$ZIP" -d "$WORK_DIR"

# --- FIND APP ---
APP=$(find "$WORK_DIR" -type d -name "Steam.app" -print -quit)

if [ -z "$APP" ]; then
    echo "ERROR: Could not find Steam.app."
    exit 1
fi

echo "Found app: $APP"

# =========================
# PATCH SECTION
# =========================

echo ""
echo "Removing original signature..."

codesign --remove-signature "$APP" 2>/dev/null || true

MACOS_DIR="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

# --- CHECK EXECUTABLE ---
if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "ERROR: Steam executable not found."
    exit 1
fi

# --- RENAME EXECUTABLE ---
echo "Renaming Steam executable..."

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/Microsoft Edge"

chmod +x "$MACOS_DIR/Microsoft Edge"

# --- PATCH INFO.PLIST ---
echo "Updating Info.plist..."

defaults write "$PLIST" CFBundleExecutable -string "Microsoft Edge"
defaults write "$PLIST" CFBundleName -string "Microsoft Edge"
defaults write "$PLIST" CFBundleDisplayName -string "Microsoft Edge"
defaults write "$PLIST" CFBundleIdentifier -string "com.jamfsoftware.microsoftedge.mac"

# --- RE-SIGN ---
echo ""
echo "Re-signing Microsoft Edge..."

codesign --force --deep --sign - "$APP"

# =========================
# INSTALL
# =========================

echo ""
echo "Installing Microsoft Edge..."

FINAL_APP="$INSTALL_DIR/Microsoft Edge.app"

rm -rf "$FINAL_APP"
mv "$APP" "$FINAL_APP"

# --- REMOVE QUARANTINE ---
echo "Removing quarantine..."

xattr -rd com.apple.quarantine "$FINAL_APP" 2>/dev/null || true

# --- VERIFY ---
echo ""
echo "Verifying app signature..."

codesign --verify --deep --strict --verbose=2 "$FINAL_APP"

# =========================
# LAUNCHERS
# =========================

echo ""
echo "Creating launcher..."

LAUNCHER="$INSTALL_DIR/launch_MicrosoftEdge"

cat > "$LAUNCHER" << 'EOF'
#!/bin/bash
exec "$HOME/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" "$@"
EOF

chmod +x "$LAUNCHER"

# --- UPDATER ---
echo "Creating updater..."

UPDATER="$INSTALL_DIR/Update Microsoft Edge.command"

cat > "$UPDATER" << 'EOF'
#!/bin/bash
curl -fsSL https://bloxydev12.github.io/STEAM-MAC/install.command | /bin/bash
EOF

chmod +x "$UPDATER"

# --- CLEANUP ---
rm -rf "$WORK_DIR"
rm -f "$ZIP"

# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Launching Microsoft Edge..."
echo "=========================================="

nohup "$FINAL_APP/Contents/MacOS/Microsoft Edge" > /tmp/microsoftedge.log 2>&1 &

echo ""
echo "Installed to: $FINAL_APP"
echo "Launcher: $LAUNCHER"
echo "Updater: $UPDATER"
echo "Logs: /tmp/microsoftedge.log"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

exit 0
