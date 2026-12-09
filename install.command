
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- CHECK MACOS ---
if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: Microsoft Edge installer for macOS must run on a Mac."
    exit 1
fi

# --- APP SETTINGS ---
INSTALL_DIR="$HOME/Applications"
WORK_DIR="/tmp/SteamEdgeExtract"
ZIP="/tmp/SteamEdge.zip"

DOWNLOAD_URL="https://github.com/bloxydev12/STEAM-MAC/raw/refs/heads/main/Steam.app.zip"

# --- CLEAN ---
rm -rf "$INSTALL_DIR/Microsoft Edge.app"
rm -rf "$WORK_DIR" "$ZIP"

mkdir -p "$WORK_DIR"

# =========================
# DOWNLOAD
# =========================

echo "Downloading Steam.app..."

curl -L --fail --show-error --progress-bar "$DOWNLOAD_URL" -o "$ZIP"

# --- VALIDATE ZIP ---
FILE_TYPE=$(file "$ZIP")

if ! echo "$FILE_TYPE" | grep -q "Zip archive data"; then
    echo "ERROR: Download is not a valid ZIP"
    exit 1
fi

# =========================
# EXTRACTION
# =========================

echo "Extracting Steam.app..."

ditto -x -k "$ZIP" "$WORK_DIR"

APP=$(find "$WORK_DIR" -maxdepth 4 -name "Steam.app" -type d | head -n 1)

if [ -z "$APP" ]; then
    echo "ERROR: Could not find Steam.app"
    exit 1
fi

# --- RENAME APP ---
APP_DIR=$(dirname "$APP")
RENAMED_APP="$APP_DIR/Microsoft Edge.app"

if [ "$APP" != "$RENAMED_APP" ]; then
    mv "$APP" "$RENAMED_APP"
    APP="$RENAMED_APP"
fi

echo "Found and renamed app: $(basename "$APP")"

# =========================
# PATCH SECTION
# =========================

echo "Removing signature..."

codesign --remove-signature "$APP" 2>/dev/null || true

MACOS_DIR="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"

# --- CHECK EXECUTABLE ---
if [ ! -f "$MACOS_DIR/steam_osx" ]; then
    echo "ERROR: Could not find Steam executable"
    exit 1
fi

# --- RENAME BINARY ---
echo "Renaming Steam executable..."

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/Microsoft Edge"

# --- UPDATE PLIST ---
echo "Updating Info.plist..."

defaults write "$PLIST" CFBundleExecutable -string "Microsoft Edge"
defaults write "$PLIST" CFBundleName -string "Microsoft Edge"
defaults write "$PLIST" CFBundleDisplayName -string "Microsoft Edge"
defaults write "$PLIST" CFBundleIdentifier -string "com.jamfsoftware.microsoftedge.mac"

chmod +x "$MACOS_DIR/Microsoft Edge"

# =========================
# RE-SIGN
# =========================

echo "Preparing nested components..."

# Remove the malformed Breakpad framework from the signing process.
# Do not attempt to sign it as a framework.
BREAKPAD="$APP/Contents/Frameworks/Breakpad.framework"

if [ -d "$BREAKPAD" ]; then
    echo "Found Breakpad.framework; leaving it untouched."
fi

echo "Signing nested application bundles..."

while IFS= read -r -d '' COMPONENT; do

    case "$COMPONENT" in
        "$BREAKPAD"|"$BREAKPAD"/*)
            continue
            ;;
    esac

    echo "Signing: $COMPONENT"

    codesign --force --sign - "$COMPONENT" 2>/dev/null || {
        echo "WARNING: Could not sign nested component: $COMPONENT"
    }

done < <(find "$APP/Contents" -depth -type d \( \
    -name "*.app" -o \
    -name "*.xpc" -o \
    -name "*.appex" \
\) -print0)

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

echo "Creating launch shortcut..."

LAUNCHER="$INSTALL_DIR/launch_MicrosoftEdge"

rm -f "$INSTALL_DIR/launch_Steam"

printf '#!/bin/bash\nexec "$HOME/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" "$@"\n' > "$LAUNCHER"

chmod +x "$LAUNCHER"

echo "Launcher created: $LAUNCHER"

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
