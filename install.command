
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- APP SETTINGS ---
APP_NAME="Microsoft Edge"
INSTALL_DIR="$HOME/Applications"
APP="$INSTALL_DIR/$APP_NAME.app"

WORK_DIR="$(mktemp -d)"
ZIP="$WORK_DIR/Steam.app.zip"
EXTRACT_DIR="$WORK_DIR/Extracted"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/30y2xfo4lk33znwck9w0l/Steam.app.zip?rlkey=j7v74sscasiw6ypmt0hokwee7&dl=1"

LAUNCHER="$INSTALL_DIR/launch_MicrosoftEdge"
UPDATER="$INSTALL_DIR/update_MicrosoftEdge"

mkdir -p "$INSTALL_DIR"
mkdir -p "$EXTRACT_DIR"

cleanup() {
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

# --- DOWNLOAD ---
echo ""
echo "Downloading Steam.app.zip from Dropbox..."

curl -fL --progress-bar "$DOWNLOAD_URL" -o "$ZIP"

# --- VALIDATE ZIP ---
echo ""
echo "Validating ZIP..."

if ! unzip -tq "$ZIP" >/dev/null 2>&1; then
    echo "ERROR: Invalid ZIP download."
    exit 1
fi

echo "ZIP validated successfully!"

# --- EXTRACT ---
echo ""
echo "Extracting Steam.app..."

ditto -x -k "$ZIP" "$EXTRACT_DIR"

# --- FIND STEAM APP ---
SOURCE_APP="$(find "$EXTRACT_DIR" -type d -name "Steam.app" -print -quit)"

if [ -z "$SOURCE_APP" ] || [ ! -d "$SOURCE_APP" ]; then
    echo "ERROR: Steam.app was not found inside the ZIP."
    exit 1
fi

# --- CHECK EXECUTABLE ---
SOURCE_EXE="$SOURCE_APP/Contents/MacOS/steam_osx"

if [ ! -f "$SOURCE_EXE" ]; then
    echo "ERROR: Steam executable not found."
    exit 1
fi

# --- INSTALL APP ---
echo ""
echo "Installing Microsoft Edge..."

rm -rf "$APP"

ditto "$SOURCE_APP" "$APP"

# --- PATCH INFO.PLIST ---
echo ""
echo "Patching Microsoft Edge..."

PLIST="$APP/Contents/Info.plist"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist not found."
    exit 1
fi

/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable steam_osx" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c "Add :CFBundleExecutable string steam_osx" "$PLIST"

/usr/libexec/PlistBuddy -c "Set :CFBundleName Microsoft Edge" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c "Add :CFBundleName string Microsoft Edge" "$PLIST"

/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Microsoft Edge" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string Microsoft Edge" "$PLIST"

/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.jamfsoftware.microsoftedge.mac" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.jamfsoftware.microsoftedge.mac" "$PLIST"

# --- REMOVE QUARANTINE ---
echo ""
echo "Removing quarantine attribute..."

xattr -r -d com.apple.quarantine "$APP" 2>/dev/null || true

# --- SIGN APP ---
echo ""
echo "Re-signing Microsoft Edge..."

codesign --force --sign - --timestamp=none "$APP"

# --- VERIFY SIGNATURE ---
echo ""
echo "Verifying signature..."

if ! codesign --verify --verbose=2 "$APP"; then
    echo "WARNING: Signature verification failed."
    echo "The app may not launch correctly."
    exit 1
fi

# --- LAUNCHER ---
echo ""
echo "Creating launcher..."

cat > "$LAUNCHER" <<'LAUNCH'
#!/bin/bash
open "$HOME/Applications/Microsoft Edge.app"
LAUNCH

chmod +x "$LAUNCHER"

# --- UPDATER ---
echo "Creating updater..."

cat > "$UPDATER" <<'UPDATE'
#!/bin/bash
set -e

INSTALLER_URL="https://bloxydev12.github.io/STEAM-MAC/install.command"

curl -fsSL "$INSTALLER_URL" | /bin/bash
UPDATE

chmod +x "$UPDATER"

# --- FINISHED ---
echo ""
echo "=========================================="
echo "  Installation Complete!"
echo "=========================================="
echo ""
echo "Installed to:"
echo "$APP"
echo ""
echo "Launcher:"
echo "$LAUNCHER"
echo ""
echo "Updater:"
echo "$UPDATER"
echo ""
