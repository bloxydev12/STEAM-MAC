
#!/bin/bash

# ==========================================
# SM - Steam macOS Installer
# ==========================================

DOWNLOAD_URL="https://cdn.fastly.steamstatic.com/client/installer/steam.dmg"
APP_NAME="sm"

INSTALL_DIR="$HOME/Applications"
TEMP_DIR="/tmp/sm_install_$$"
FINAL_PATH="$INSTALL_DIR/${APP_NAME}.app"

set -e

echo "================================"
echo "       SM Steam Installer"
echo "================================"

mkdir -p "$INSTALL_DIR" "$TEMP_DIR"

# Download
echo "Downloading Steam..."
curl -fL "$DOWNLOAD_URL" -o "$TEMP_DIR/steam.dmg"

# Mount
mkdir -p "$TEMP_DIR/mount"

hdiutil attach "$TEMP_DIR/steam.dmg" \
    -mountpoint "$TEMP_DIR/mount" \
    -nobrowse -quiet

# Find application
APP_PATH=$(find "$TEMP_DIR/mount" \
    -maxdepth 3 -name "Steam.app" -print -quit)

if [ -z "$APP_PATH" ]; then
    echo "Steam.app not found!"
    hdiutil detach "$TEMP_DIR/mount" -quiet || true
    exit 1
fi

# Copy application
echo "Installing sm.app..."
rm -rf "$FINAL_PATH"
ditto "$APP_PATH" "$FINAL_PATH"

hdiutil detach "$TEMP_DIR/mount" -quiet

# Generate random bundle identifier
RANDOM_ID=$(LC_ALL=C tr -dc 'a-z0-9' </dev/urandom | head -c 12 || true)
BUNDLE_ID="leo.sm.${RANDOM_ID}"

echo "Bundle ID: $BUNDLE_ID"

# Rename executable only if safe to preserve app integrity
echo "Preserving original Steam executable and signature."

# Create launcher
cat > "$INSTALL_DIR/launch_sm" << EOF
#!/bin/bash
open "$FINAL_PATH"
EOF

chmod +x "$INSTALL_DIR/launch_sm"

# Cleanup
rm -rf "$TEMP_DIR"

echo ""
echo "Installed: $FINAL_PATH"
echo "Launcher: $INSTALL_DIR/launch_sm"
echo ""
echo "Launching SM..."

open "$FINAL_PATH"

echo "Done!"
