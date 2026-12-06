
#!/bin/bash

set -e

APP_NAME="Microsoft Edge"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"
INSTALL_DIR="$HOME/Applications"
TEMP_DIR="$(mktemp -d)"

trap 'rm -rf "$TEMP_DIR"' EXIT

echo "Downloading $APP_NAME..."

curl -fL "$ZIP_URL" -o "$TEMP_DIR/app.zip"

echo "Extracting app..."

ditto -x -k "$TEMP_DIR/app.zip" "$TEMP_DIR/extracted"

APP_PATH="$TEMP_DIR/extracted/$APP_NAME.app"

if [ ! -d "$APP_PATH" ]; then
    echo "ERROR: App not found in ZIP."
    exit 1
fi

echo "Checking app signature..."

codesign --verify --deep --strict "$APP_PATH"

echo "Installing..."

mkdir -p "$INSTALL_DIR"

rm -rf "$INSTALL_DIR/$APP_NAME.app"

ditto "$APP_PATH" "$INSTALL_DIR/$APP_NAME.app"

echo "Installation complete!"
echo "Location: $INSTALL_DIR/$APP_NAME.app"

echo "Opening app..."

open "$INSTALL_DIR/$APP_NAME.app"
