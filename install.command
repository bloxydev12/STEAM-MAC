
#!/bin/bash
set -e

echo "=========================================="
echo "  Microsoft Edge Mac Installer"
echo "=========================================="

# --- CLEAN ---
INSTALL_DIR="$HOME/Applications"
WORK_DIR="/tmp/SteamEdgeExtract"
DMG="$WORK_DIR/steam.dmg"
MOUNT="$WORK_DIR/mount"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$MOUNT" "$INSTALL_DIR"

# --- DOWNLOAD ---
DOWNLOAD_URL="https://cdn.akamai.steamstatic.com/client/installer/steam.dmg"

echo "Downloading Steam..."

curl -L --fail --show-error --progress-bar \
"$DOWNLOAD_URL" -o "$DMG"

# --- VALIDATE ---
if ! file "$DMG" | grep -qi "Apple Disk Image"; then
    echo "ERROR: Invalid DMG download"
    exit 1
fi

# --- EXTRACT ---
echo "Mounting Steam..."

hdiutil attach "$DMG" \
-nobrowse -readonly -mountpoint "$MOUNT"

APP="$MOUNT/Steam.app"

if [ ! -d "$APP" ]; then
    echo "ERROR: Steam.app not found"
    hdiutil detach "$MOUNT" -force || true
    exit 1
fi

ditto "$APP" "$WORK_DIR/Microsoft Edge.app"

hdiutil detach "$MOUNT" -force

APP="$WORK_DIR/Microsoft Edge.app"
PLIST="$APP/Contents/Info.plist"
MACOS_DIR="$APP/Contents/MacOS"

# =========================
# PATCH SECTION
# =========================

echo "Patching Microsoft Edge..."

# Remove original signature
codesign --remove-signature "$APP" 2>/dev/null || true

# Rename main executable
if [ -f "$MACOS_DIR/steam_osx" ]; then
    mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/Microsoft Edge"
else
    echo "ERROR: steam_osx executable not found"
    exit 1
fi

echo "Renamed executable: steam_osx -> Microsoft Edge"

# Update Info.plist
/usr/libexec/PlistBuddy -c \
"Set :CFBundleExecutable 'Microsoft Edge'" "$PLIST"

/usr/libexec/PlistBuddy -c \
"Set :CFBundleName 'Microsoft Edge'" "$PLIST"

/usr/libexec/PlistBuddy -c \
"Set :CFBundleIdentifier 'com.jamfsoftware.microsoftedge.mac'" "$PLIST"

# Add display name
/usr/libexec/PlistBuddy -c \
"Add :CFBundleDisplayName string 'Microsoft Edge'" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c \
"Set :CFBundleDisplayName 'Microsoft Edge'" "$PLIST"

chmod +x "$MACOS_DIR/Microsoft Edge"

# --- SIGN ---
echo "Re-signing app..."

codesign --force --deep --sign - "$APP"

# --- INSTALL ---
FINAL_APP_PATH="$INSTALL_DIR/Microsoft Edge.app"

rm -rf "$FINAL_APP_PATH"
mv "$APP" "$FINAL_APP_PATH"

# Remove quarantine
xattr -rd com.apple.quarantine "$FINAL_APP_PATH" 2>/dev/null || true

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

WORK="/tmp/SteamEdgeUpdater"
MOUNT="$WORK/mount"

rm -rf "$WORK"
mkdir -p "$MOUNT"

echo "Downloading Steam..."

curl -L --fail --show-error \
"https://cdn.akamai.steamstatic.com/client/installer/steam.dmg" \
-o "$WORK/steam.dmg"

hdiutil attach "$WORK/steam.dmg" \
-nobrowse -readonly -mountpoint "$MOUNT"

ditto "$MOUNT/Steam.app" "$WORK/Microsoft Edge.app"

hdiutil detach "$MOUNT" -force

APP="$WORK/Microsoft Edge.app"
PLIST="$APP/Contents/Info.plist"
MACOS_DIR="$APP/Contents/MacOS"

codesign --remove-signature "$APP" 2>/dev/null || true

mv "$MACOS_DIR/steam_osx" "$MACOS_DIR/Microsoft Edge"

/usr/libexec/PlistBuddy -c \
"Set :CFBundleExecutable 'Microsoft Edge'" "$PLIST"

/usr/libexec/PlistBuddy -c \
"Set :CFBundleName 'Microsoft Edge'" "$PLIST"

/usr/libexec/PlistBuddy -c \
"Set :CFBundleIdentifier 'com.jamfsoftware.microsoftedge.mac'" "$PLIST"

/usr/libexec/PlistBuddy -c \
"Add :CFBundleDisplayName string 'Microsoft Edge'" "$PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c \
"Set :CFBundleDisplayName 'Microsoft Edge'" "$PLIST"

chmod +x "$MACOS_DIR/Microsoft Edge"

codesign --force --deep --sign - "$APP"

rm -rf "$HOME/Applications/Microsoft Edge.app"
mv "$APP" "$HOME/Applications/Microsoft Edge.app"

xattr -rd com.apple.quarantine \
"$HOME/Applications/Microsoft Edge.app" 2>/dev/null || true

rm -rf "$WORK"

echo "Updated successfully!"
open "$HOME/Applications/Microsoft Edge.app"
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
echo ""
echo "Microsoft Edge app bundle installed."
sleep 5
