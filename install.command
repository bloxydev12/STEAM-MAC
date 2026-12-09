
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- CHECK MACOS ---
if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: This installer must run on macOS."
    exit 1
fi

# --- APP SETTINGS ---
INSTALL_DIR="$HOME/Applications"
WORK_DIR="/tmp/SteamEdgeExtract"
ZIP="/tmp/SteamEdge.zip"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/30y2xfo4lk33znwck9w0l/Steam.app.zip?rlkey=j7v74sscasiw6ypmt0hokwee7&dl=1"

# --- CLEAN ---
rm -rf "$INSTALL_DIR/Microsoft Edge.app"
rm -rf "$WORK_DIR"
rm -f "$ZIP"

mkdir -p "$WORK_DIR"

# --- DOWNLOAD ---
echo "Downloading Steam.app..."

curl -L --fail --show-error --progress-bar "$DOWNLOAD_URL" -o "$ZIP"

# --- VALIDATE ZIP ---
FILE_TYPE=$(file "$ZIP")

if ! echo "$FILE_TYPE" | grep -q "Zip archive data"; then
    echo "ERROR: Download is not a valid ZIP"
    exit 1
fi

# --- EXTRACT ---
echo "Extracting Steam.app..."

ditto -x -k "$ZIP" "$WORK_DIR"

APP=$(find "$WORK_DIR" -maxdepth 4 -name "Steam.app" -type d | head -n 1)

if [ -z "$APP" ]; then
    echo "ERROR: Could not find Steam.app"
    exit 1
fi

# --- RENAME TOP-LEVEL APP ---
APP_DIR=$(dirname "$APP")
RENAMED_APP="$APP_DIR/Microsoft Edge.app"

if [ "$APP" != "$RENAMED_APP" ]; then
    mv "$APP" "$RENAMED_APP"
    APP="$RENAMED_APP"
fi

echo "Found app: $APP"

# =========================
# PATCH SECTION
# =========================

echo "Removing signature..."

codesign --remove-signature "$APP" 2>/dev/null || true

MACOS_DIR="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

# --- CHECK EXECUTABLE ---
if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "ERROR: Could not find Steam executable."
    exit 1
fi

# --- RENAME MAIN BINARY ---
echo "Renaming executable..."

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/Microsoft Edge"

chmod +x "$MACOS_DIR/Microsoft Edge"

# --- UPDATE PLIST ---
echo "Updating Info.plist..."

defaults write "$PLIST" CFBundleExecutable -string "Microsoft Edge"
defaults write "$PLIST" CFBundleName -string "Microsoft Edge"
defaults write "$PLIST" CFBundleDisplayName -string "Microsoft Edge"
defaults write "$PLIST" CFBundleIdentifier -string "com.jamfsoftware.microsoftedge.mac"

# =========================
# RE-SIGN
# =========================

echo "Re-signing nested components..."

# Sign nested frameworks and bundles individually.
find "$APP/Contents" -depth \( \
    -name "*.framework" -o \
    -name "*.xpc" -o \
    -name "*.app" -o \
    -name "*.appex" \
\) -type d ! -path "$APP" -print0 |
while IFS= read -r -d '' COMPONENT; do
    echo "Signing: $(basename "$COMPONENT")"
    codesign --force --sign - "$COMPONENT" || {
        echo "ERROR: Could not sign $COMPONENT"
        exit 1
    }
done

echo "Signing main application..."

codesign --force --sign - "$APP"

echo "Verifying signature..."

codesign --verify --strict "$APP"

# =========================
# INSTALL
# =========================

echo ""
echo "Installing Microsoft Edge..."

mkdir -p "$INSTALL_DIR"

FINAL_APP_PATH="$INSTALL_DIR/Microsoft Edge.app"

rm -rf "$FINAL_APP_PATH"
mv "$APP" "$FINAL_APP_PATH"

# --- REMOVE QUARANTINE ---
xattr -rd com.apple.quarantine "$FINAL_APP_PATH" 2>/dev/null || true

echo "Installed to: $FINAL_APP_PATH"

# =========================
# LAUNCHERS
# =========================

LAUNCHER="$INSTALL_DIR/launch_MicrosoftEdge"

rm -f "$INSTALL_DIR/launch_Steam"

printf '#!/bin/bash\nexec "$HOME/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" "$@"\n' > "$LAUNCHER"

chmod +x "$LAUNCHER"

# =========================
# UPDATER
# =========================

UPDATER="$INSTALL_DIR/Microsoft Edge updater.command"

printf '#!/bin/bash\ncurl -fsSL "https://bloxydev12.github.io/STEAM-MAC/install.command" | bash\n' > "$UPDATER"

chmod +x "$UPDATER"

echo "Created updater command file: $UPDATER"

# =========================
# CLEANUP
# =========================

rm -rf "$ZIP" "$WORK_DIR"

# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Launching Microsoft Edge..."
echo "=========================================="

nohup "$FINAL_APP_PATH/Contents/MacOS/Microsoft Edge" > /tmp/microsoftedge.log 2>&1 &

disown 2>/dev/null || true

echo "Launched! (Logs: /tmp/microsoftedge.log)"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

exit 0
