
#!/bin/bash
set -Eeuo pipefail

APP_NAME="Microsoft Edge.app"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

DEST="$HOME/Applications"
APP_DEST="$DEST/$APP_NAME"

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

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
    echo "ERROR: Microsoft Edge.app not found."
    exit 1
fi

echo "Checking application structure..."

PLIST="$APP_PATH/Contents/Info.plist"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

EXECUTABLE=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST")

EXE="$APP_PATH/Contents/MacOS/$EXECUTABLE"

if [ ! -f "$EXE" ]; then
    echo "ERROR: Application executable missing: $EXECUTABLE"
    exit 1
fi

echo "Application executable found: $EXECUTABLE"

echo "Installing complete application..."

if [ -e "$APP_DEST" ]; then
    rm -rf "$APP_DEST"
fi

ditto "$APP_PATH" "$APP_DEST"

echo "Verifying installation..."

INSTALLED_PLIST="$APP_DEST/Contents/Info.plist"
INSTALLED_EXE="$APP_DEST/Contents/MacOS/$EXECUTABLE"

if [ ! -f "$INSTALLED_PLIST" ]; then
    echo "ERROR: Installation verification failed."
    exit 1
fi

if [ ! -f "$INSTALLED_EXE" ]; then
    echo "ERROR: Executable was not installed."
    exit 1
fi

echo "Executable installed at:"
echo "$INSTALLED_EXE"

echo "Refreshing macOS application registration..."

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

"$LSREGISTER" -f "$APP_DEST"

echo "=================================="
echo " Installation successful!"
echo "=================================="

echo "Opening Applications folder..."
open "$DEST"
