
#!/bin/bash

# ==========================================
# Steam macOS Installer
# App name: sm
# ==========================================

DOWNLOAD_URL="https://cdn.fastly.steamstatic.com/client/installer/steam.dmg"
APP_NAME="sm"

INSTALL_DIR="$HOME/Applications"
TEMP_DIR="/tmp/sm_install_$$"
FINAL_PATH="$INSTALL_DIR/${APP_NAME}.app"
LOG_FILE="/tmp/sm.log"

set -e

echo "================================"
echo "       SM Steam Installer"
echo "================================"

# Prepare directories
mkdir -p "$INSTALL_DIR"
mkdir -p "$TEMP_DIR"

# Download Steam
echo "Downloading Steam..."
curl -fL "$DOWNLOAD_URL" -o "$TEMP_DIR/steam.dmg"

# Mount DMG
mkdir -p "$TEMP_DIR/mount"

hdiutil attach "$TEMP_DIR/steam.dmg" \
    -mountpoint "$TEMP_DIR/mount" \
    -nobrowse -quiet

# Find Steam application
APP_PATH=$(find "$TEMP_DIR/mount" \
    -maxdepth 2 -name "Steam.app" -print -quit)

if [ -z "$APP_PATH" ]; then
    echo "Steam.app not found!"
    hdiutil detach "$TEMP_DIR/mount" -quiet || true
    exit 1
fi

# Copy application
echo "Installing sm.app..."

rm -rf "$FINAL_PATH"
ditto "$APP_PATH" "$FINAL_PATH"

# Unmount DMG
hdiutil detach "$TEMP_DIR/mount" -quiet

# Create launcher
cat > "$INSTALL_DIR/launch_sm" << EOF
#!/bin/bash
open "$FINAL_PATH"
EOF

chmod +x "$INSTALL_DIR/launch_sm"

# Cleanup
rm -rf "$TEMP_DIR"

echo ""
echo "Installed successfully!"
echo "Location: $FINAL_PATH"
echo ""

# Launch Steam
open "$FINAL_PATH"

echo "Steam launched as sm.app"
