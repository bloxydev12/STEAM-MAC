
#!/bin/bash

set -e

APP_NAME="Microsoft Edge"
ZIP_NAME="Microsoft Edge.app.zip"
INSTALL_DIR="/Applications"
TEMP_DIR="$(mktemp -d)"

trap 'rm -rf "$TEMP_DIR"' EXIT

echo "Downloading Microsoft Edge..."

curl -fL \
"https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip" \
-o "$TEMP_DIR/$ZIP_NAME"

echo "Extracting app..."

ditto -x -k "$TEMP_DIR/$ZIP_NAME" "$TEMP_DIR"

if [ ! -d "$TEMP_DIR/$APP_NAME.app" ]; then
    echo "ERROR: Microsoft Edge.app was not found inside the ZIP!"
    exit 1
fi

echo "Installing Microsoft Edge..."

sudo mkdir -p "$INSTALL_DIR"
sudo rm -rf "$INSTALL_DIR/$APP_NAME.app"
sudo ditto "$TEMP_DIR/$APP_NAME.app" "$INSTALL_DIR/$APP_NAME.app"

echo "Hiding app in Finder..."

sudo chflags hidden "$INSTALL_DIR/$APP_NAME.app"

echo "================================"
echo "Microsoft Edge installed!"
echo "================================"
