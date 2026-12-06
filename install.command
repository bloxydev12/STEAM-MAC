#!/bin/bash

set -e

APP_NAME="Microsoft Edge.app"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

TEMP_DIR="$(mktemp -d)"
DEST="$HOME/Applications"

mkdir -p "$DEST"

echo "Downloading app..."
curl -L "$ZIP_URL" -o "$TEMP_DIR/app.zip"

echo "Extracting app..."
unzip -q "$TEMP_DIR/app.zip" -d "$TEMP_DIR"

echo "Installing complete app..."
APP_PATH="$(find "$TEMP_DIR" -name "$APP_NAME" -type d -print -quit)"

if [ -z "$APP_PATH" ]; then
    echo "Could not find $APP_NAME inside the ZIP."
    exit 1
fi

rm -rf "$DEST/$APP_NAME"
ditto "$APP_PATH" "$DEST/$APP_NAME"

rm -rf "$TEMP_DIR"

echo "Installation complete!"
open "$DEST/$APP_NAME"
