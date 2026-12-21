
#!/bin/bash

# ==========================================
# SM - Steam macOS Installer
# Permanent + Temporary Installation
# ==========================================

DOWNLOAD_URL="https://cdn.fastly.steamstatic.com/client/installer/steam.dmg"

APP_NAME="Steam"
TEMP_DIR="/tmp/sm_install_$$"
LOG_FILE="/tmp/sm.log"

set -e

echo "=========================================="
echo "       SM - Steam Installer"
echo "=========================================="
echo ""
echo "1. Permanent installation"
echo "2. Temporary installation"
echo ""

read -p "Choose installation type (1/2): " CHOICE

case "$CHOICE" in
    1)
        INSTALL_DIR="$HOME/Applications"
        echo "Selected permanent installation."
        ;;
    2)
        INSTALL_DIR="/tmp/SteamTemp"
        echo "Selected temporary installation."
        ;;
    *)
        echo "Invalid choice!"
        exit 1
        ;;
esac

FINAL_PATH="$INSTALL_DIR/${APP_NAME}.app"

mkdir -p "$INSTALL_DIR"
mkdir -p "$TEMP_DIR/mount"

cleanup() {
    hdiutil detach "$TEMP_DIR/mount" -quiet 2>/dev/null || true
    rm -rf "$TEMP_DIR"
}

trap cleanup EXIT

echo "Downloading Steam..."

curl -fL "$DOWNLOAD_URL" -o "$TEMP_DIR/steam.dmg"

echo "Mounting Steam DMG..."

hdiutil attach "$TEMP_DIR/steam.dmg" \
    -mountpoint "$TEMP_DIR/mount" \
    -nobrowse -quiet

APP_PATH=$(find "$TEMP_DIR/mount" -maxdepth 3 \
    -name "Steam.app" -print -quit)

if [ -z "$APP_PATH" ]; then
    echo "Steam.app not found!"
    exit 1
fi

echo "Copying Steam..."

STAGING="$TEMP_DIR/Steam.app"

ditto "$APP_PATH" "$STAGING"

# Verify executable
EXECUTABLE=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" \
    "$STAGING/Contents/Info.plist")

if [ ! -f "$STAGING/Contents/MacOS/$EXECUTABLE" ]; then
    echo "Executable verification failed!"
    exit 1
fi

# Verify signature
echo "Checking application signature..."

codesign --verify --deep --strict "$STAGING"

# Install application
echo "Installing Steam..."

rm -rf "$FINAL_PATH"
mv "$STAGING" "$FINAL_PATH"

cleanup
trap - EXIT

echo "Installed: $FINAL_PATH"

# Create launcher
LAUNCHER="$INSTALL_DIR/launch_steam"

cat > "$LAUNCHER" <<EOF
#!/bin/bash
open "$FINAL_PATH"
EOF

chmod +x "$LAUNCHER"

# Final verification
if [ ! -d "$FINAL_PATH/Contents" ]; then
    echo "Installation verification failed!"
    exit 1
fi

echo "=========================================="
echo "Steam successfully installed!"
echo "Installation type: $CHOICE"
echo "App: $FINAL_PATH"
echo "Launcher: $LAUNCHER"
echo "Log: $LOG_FILE"
echo "=========================================="

open "$FINAL_PATH"
