
#!/bin/bash

set -e

APP_NAME="sm"
INSTALL_DIR="$HOME/Applications"
TEMP_DIR=$(mktemp -d)
FINAL_PATH="$INSTALL_DIR/sm.app"
DMG="$TEMP_DIR/steam.dmg"
MOUNT="$TEMP_DIR/mount"

echo "Downloading Steam..."

mkdir -p "$INSTALL_DIR" "$MOUNT"

curl -fL \
"https://cdn.fastly.steamstatic.com/client/installer/steam.dmg" \
-o "$DMG"

echo "Mounting installer..."

hdiutil attach "$DMG" \
-mountpoint "$MOUNT" \
-nobrowse -quiet

APP_PATH=$(find "$MOUNT" -maxdepth 3 \
-name "Steam.app" -print -quit)

if [ -z "$APP_PATH" ]; then
    hdiutil detach "$MOUNT" -quiet || true
    echo "Steam application not found."
    rm -rf "$TEMP_DIR"
    exit 1
fi

echo "Installing sm.app..."

rm -rf "$FINAL_PATH"
ditto "$APP_PATH" "$FINAL_PATH"

hdiutil detach "$MOUNT" -quiet

# Preserve original code signature.
# Set Finder display name where supported.
# The app bundle itself is named sm.app.

# Create launcher
cat > "$INSTALL_DIR/launch_sm" <<EOF
#!/bin/bash
open "$FINAL_PATH"
EOF

chmod +x "$INSTALL_DIR/launch_sm"

rm -rf "$TEMP_DIR"

echo "================================"
echo "Installation complete!"
echo "App: $FINAL_PATH"
echo "Launcher: $INSTALL_DIR/launch_sm"
echo "================================"

open "$FINAL_PATH"
