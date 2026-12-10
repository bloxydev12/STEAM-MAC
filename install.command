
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
# CLEAN
# =========================

INSTALL_DIR="$HOME/Applications"
FINAL_APP_PATH="$INSTALL_DIR/sm.app"

rm -rf /tmp/Steam.zip /tmp/SteamExtract
mkdir -p "$INSTALL_DIR"

# =========================
# DOWNLOAD
# =========================

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/30y2xfo4lk33znwck9w0l/Steam.app.zip?rlkey=j7v74sscasiw6ypmt0hokwee7&st=ukc3oui8&dl=0"

echo "Downloading Steam..."

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" \
    -o /tmp/Steam.zip

# =========================
# VALIDATE
# =========================

if ! file /tmp/Steam.zip | grep -q "Zip archive data"; then
    echo "ERROR: Invalid ZIP archive"
    exit 1
fi

# =========================
# EXTRACT
# =========================

mkdir -p /tmp/SteamExtract

ditto -x -k /tmp/Steam.zip /tmp/SteamExtract

APP=$(find /tmp/SteamExtract -maxdepth 4 -name "*.app" -print | head -n 1)

if [ -z "$APP" ]; then
    echo "ERROR: Could not find app bundle"
    exit 1
fi

echo "Found app: $APP"

# =========================
# GET VERSION
# =========================

PLIST="$APP/Contents/Info.plist"

if [ -f "$PLIST" ]; then
    STEAM_VERSION=$(
        /usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$PLIST" 2>/dev/null || true
    )
else
    STEAM_VERSION=""
fi

if [ -z "$STEAM_VERSION" ]; then
    STEAM_VERSION="Unknown"
fi

echo "Detected version: $STEAM_VERSION"

# =========================
# FIND EXECUTABLE
# =========================

MACOS_DIR="$APP/Contents/MacOS"

if [ ! -d "$MACOS_DIR" ]; then
    echo "ERROR: Contents/MacOS not found"
    exit 1
fi

ORIGINAL_EXECUTABLE=$(
    /usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST" 2>/dev/null || true
)

if [ -z "$ORIGINAL_EXECUTABLE" ]; then
    echo "ERROR: CFBundleExecutable missing from Info.plist"
    ls -la "$MACOS_DIR"
    exit 1
fi

STEAM_BIN="$MACOS_DIR/$ORIGINAL_EXECUTABLE"

if [ ! -f "$STEAM_BIN" ]; then
    echo "ERROR: Executable not found: $STEAM_BIN"
    ls -la "$MACOS_DIR"
    exit 1
fi

echo "Found executable: $ORIGINAL_EXECUTABLE"

# =========================
# PATCH SECTION
# =========================

echo "Removing signature..."

codesign --remove-signature "$APP" 2>/dev/null || true

# Rename executable inside app first.
if [ "$ORIGINAL_EXECUTABLE" != "sm" ]; then
    mv "$STEAM_BIN" "$MACOS_DIR/sm"
fi

chmod +x "$MACOS_DIR/sm"

# Generate random bundle ID.
RANDOM_PART1=$(LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c 6 || true)
RANDOM_PART2=$(LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c 3 || true)

BUNDLE_ID="leo.${RANDOM_PART1}.${RANDOM_PART2}"

echo "Generated Bundle ID: $BUNDLE_ID"

# Update app plist.
defaults write "$PLIST" CFBundleExecutable -string "sm"
defaults write "$PLIST" CFBundleName -string "sm"
defaults write "$PLIST" CFBundleDisplayName -string "sm"
defaults write "$PLIST" CFBundleIdentifier -string "$BUNDLE_ID"

# =========================
# NESTED APP PATCHING
# =========================

echo "Checking nested app bundles..."

while IFS= read -r -d '' NESTED_APP; do

    NESTED_PLIST="$NESTED_APP/Contents/Info.plist"

    if [ ! -f "$NESTED_PLIST" ]; then
        continue
    fi

    NESTED_NAME=$(
        /usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$NESTED_PLIST" 2>/dev/null || true
    )

    if [ -z "$NESTED_NAME" ]; then
        continue
    fi

    NESTED_MACOS="$NESTED_APP/Contents/MacOS"
    NESTED_BIN="$NESTED_MACOS/$NESTED_NAME"

    if [ -f "$NESTED_BIN" ]; then
        echo "Found nested executable: $NESTED_NAME"
    fi

done < <(find "$APP" -mindepth 2 -name "*.app" -print0)

# =========================
# SIGN APP
# =========================

echo "Re-signing app..."

codesign --force --deep --sign - "$APP"

# =========================
# INSTALL
# =========================

echo "Installing sm.app..."

rm -rf "$FINAL_APP_PATH"

mv "$APP" "$FINAL_APP_PATH"

# Remove quarantine.
xattr -rd com.apple.quarantine "$FINAL_APP_PATH" 2>/dev/null || true

echo "Installed to: $FINAL_APP_PATH"

# =========================
# LAUNCHER
# =========================

LAUNCHER="$INSTALL_DIR/launch_sm"

printf '#!/bin/bash\nexec "$HOME/Applications/sm.app/Contents/MacOS/sm" "$@"\n' > "$LAUNCHER"

chmod +x "$LAUNCHER"

# =========================
# CLEANUP
# =========================

rm -rf /tmp/Steam.zip /tmp/SteamExtract

# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Launching sm..."
echo "=========================================="

nohup "$FINAL_APP_PATH/Contents/MacOS/sm" > /tmp/sm.log 2>&1 &
disown

echo "Launched! Logs: /tmp/sm.log"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

sleep 5
exit 0
