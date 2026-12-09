
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- SETTINGS ---
INSTALL_DIR="$HOME/Applications"
WORK_DIR="/tmp/SteamEdgeExtract"
EXTRACT_DIR="$WORK_DIR/extracted"
ZIP="$WORK_DIR/Steam.app.zip"

DROPBOX_URL="https://www.dropbox.com/scl/fi/30y2xfo4lk33znwck9w0l/Steam.app.zip?rlkey=j7v74sscasiw6ypmt0hokwee7&dl=1"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$EXTRACT_DIR" "$INSTALL_DIR"

# --- DOWNLOAD ---
echo "Downloading Steam.app.zip from Dropbox..."

curl -fL --show-error --progress-bar \
"$DROPBOX_URL" -o "$ZIP"

# --- VALIDATE ---
echo "Validating ZIP..."

if ! unzip -tq "$ZIP" >/dev/null 2>&1; then
    echo "ERROR: Invalid Steam ZIP download"
    file "$ZIP"
    exit 1
fi

echo "ZIP validated successfully!"

# --- EXTRACT ---
echo "Extracting Steam.app..."

ditto -x -k "$ZIP" "$EXTRACT_DIR"

SOURCE_APP="$(find "$EXTRACT_DIR" -type d -name "Steam.app" -print -quit)"

if [ -z "$SOURCE_APP" ] || [ ! -d "$SOURCE_APP" ]; then
    echo "ERROR: Steam.app not found inside ZIP"
    exit 1
fi

# --- COPY APP ---
ditto "$SOURCE_APP" "$WORK_DIR/Microsoft Edge.app"

APP="$WORK_DIR/Microsoft Edge.app"
PLIST="$APP/Contents/Info.plist"
MACOS_DIR="$APP/Contents/MacOS"

# --- PATCH ---
echo "Patching Microsoft Edge..."

if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "ERROR: Original Steam executable not found"
    exit 1
fi

# Remove original signature
codesign --remove-signature "$APP" 2>/dev/null || true

# Keep original executable name
/usr/libexec/PlistBuddy -c \
"Set :CFBundleExecutable steam_osx" "$PLIST"

# Change application identity
/usr/libexec/PlistBuddy -c \
"Set :CFBundleName 'Microsoft Edge'" "$PLIST"

/usr/libexec/PlistBuddy -c \
"Set :CFBundleIdentifier 'com.jamfsoftware.microsoftedge.mac'" "$PLIST"

# Set display name
/usr/libexec/PlistBuddy -c \
"Add :CFBundleDisplayName string 'Microsoft Edge'" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c \
"Set :CFBundleDisplayName 'Microsoft Edge'" "$PLIST"

# --- SIGN ---
echo "Re-signing Microsoft Edge..."

codesign --force --deep --sign - "$APP"

# --- INSTALL ---
FINAL_APP_PATH="$INSTALL_DIR/Microsoft Edge.app"

rm -rf "$FINAL_APP_PATH"
mv "$APP" "$FINAL_APP_PATH"

# Remove quarantine
xattr -rd com.apple.quarantine \
"$FINAL_APP_PATH" 2>/dev/null || true

echo "Installed to: $FINAL_APP_PATH"

# --- LAUNCHER ---
LAUNCHER="$INSTALL_DIR/launch_MicrosoftEdge"

cat > "$LAUNCHER" << 'EOF'
#!/bin/bash
open "$HOME/Applications/Microsoft Edge.app"
EOF

chmod +x "$LAUNCHER"

# --- UPDATER ---
UPDATER="$INSTALL_DIR/Microsoft Edge updater.command"

cat > "$UPDATER" << 'EOF'
#!/bin/bash
set -e

echo "Updating Microsoft Edge..."

curl -fsSL \
"https://bloxydev12.github.io/STEAM-MAC/install.command" | /bin/bash
EOF

chmod +x "$UPDATER"

echo "Created updater: $UPDATER"

# --- CLEANUP ---
rm -rf "$WORK_DIR"

# --- LAUNCH ---
echo ""
echo "=========================================="
echo "  Launching Microsoft Edge..."
echo "=========================================="

open "$FINAL_APP_PATH"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

echo "Microsoft Edge installed successfully."

sleep 5
