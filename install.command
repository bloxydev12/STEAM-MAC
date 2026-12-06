
#!/bin/bash

set -e

echo "=========================================="
echo "  Microsoft Edge Installer"
echo "=========================================="

APP_NAME="Microsoft Edge"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

INSTALL_DIR="$HOME/Applications"
TEMP_DIR="/tmp/edge_install"

echo "Preparing installer..."

rm -rf "$TEMP_DIR"
mkdir -p "$TEMP_DIR"

echo "Downloading app..."

curl -fL --show-error "$ZIP_URL" -o "$TEMP_DIR/app.zip"

echo "Checking ZIP..."

if ! unzip -tq "$TEMP_DIR/app.zip" >/dev/null; then
    echo "ERROR: Invalid ZIP file."
    exit 1
fi

echo "Extracting app..."

mkdir -p "$TEMP_DIR/extracted"
ditto -x -k "$TEMP_DIR/app.zip" "$TEMP_DIR/extracted"

APP=$(find "$TEMP_DIR/extracted" -type d -name "$APP_NAME.app" -print -quit)

if [ -z "$APP" ]; then
    echo "ERROR: Microsoft Edge.app not found."
    exit 1
fi

echo "Checking executable..."

EXECUTABLE=$(/usr/libexec/PlistBuddy \
-c "Print :CFBundleExecutable" \
"$APP/Contents/Info.plist")

if [ ! -f "$APP/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Main executable is missing."
    exit 1
fi

echo "Installing..."

mkdir -p "$INSTALL_DIR"

rm -rf "$INSTALL_DIR/$APP_NAME.app"

ditto "$APP" "$INSTALL_DIR/$APP_NAME.app"

echo "Installation complete!"

echo "Installed at:"
echo "$INSTALL_DIR/$APP_NAME.app"

echo "Checking app signature..."

codesign --verify --deep --strict "$INSTALL_DIR/$APP_NAME.app"

echo "Launching app..."

open "$INSTALL_DIR/$APP_NAME.app"

rm -rf "$TEMP_DIR"

echo "=========================================="
echo "  Finished!"
echo "=========================================="
