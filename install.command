
#!/bin/bash

set -Eeuo pipefail

APP_NAME="Microsoft Edge.app"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

DEST="$HOME/Applications"
TEMP_DIR="$(mktemp -d)"
APP_DEST="$DEST/$APP_NAME"

cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

echo "=================================="
echo " Microsoft Edge Installer"
echo "=================================="

mkdir -p "$DEST"

echo "Downloading Microsoft Edge..."
curl -fL --retry 3 "$ZIP_URL" -o "$TEMP_DIR/app.zip"

echo "Checking downloaded archive..."
unzip -tq "$TEMP_DIR/app.zip"

echo "Extracting application..."
mkdir -p "$TEMP_DIR/extracted"
ditto -x -k "$TEMP_DIR/app.zip" "$TEMP_DIR/extracted"

echo "Locating application..."
APP_PATH="$(find "$TEMP_DIR/extracted" -type d -name "$APP_NAME" -print -quit)"

if [ -z "$APP_PATH" ]; then
    echo "ERROR: Microsoft Edge.app was not found."
    exit 1
fi

echo "Checking application structure..."

PLIST="$APP_PATH/Contents/Info.plist"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist is missing."
    exit 1
fi

EXECUTABLE=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST")

if [ ! -f "$APP_PATH/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Application executable is missing: $EXECUTABLE"
    exit 1
fi

echo "Application executable found: $EXECUTABLE"

echo "Installing complete application..."

rm -rf "$APP_DEST"

ditto "$APP_PATH" "$APP_DEST"

echo "Verifying installation..."

if [ ! -f "$APP_DEST/Contents/Info.plist" ]; then
    echo "ERROR: Installation verification failed."
    exit 1
fi

if [ ! -f "$APP_DEST/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Executable was not installed."
    exit 1
fi

echo "=================================="
echo " Installation successful!"
echo "=================================="

open "$APP_DEST"
