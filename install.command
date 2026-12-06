
#!/bin/bash
set -euo pipefail

APP_NAME="Microsoft Edge.app"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

TEMP_DIR="$(mktemp -d)"
ZIP_FILE="$TEMP_DIR/app.zip"
EXTRACT_DIR="$TEMP_DIR/Extracted"

cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

echo "Downloading Microsoft Edge..."

curl -fL --show-error "$ZIP_URL" -o "$ZIP_FILE"

echo "Checking ZIP integrity..."

if ! ditto -x -k "$ZIP_FILE" "$EXTRACT_DIR"; then
    echo "ERROR: Failed to extract application."
    exit 1
fi

echo "Locating application..."

APP_PATH="$(find "$EXTRACT_DIR" \
    -name "$APP_NAME" -type d -print -quit)"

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

EXECUTABLE=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST")

if [ ! -f "$APP_PATH/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Executable is missing."
    exit 1
fi

if [ ! -d "$APP_PATH/Contents/Resources" ]; then
    echo "ERROR: Resources folder is missing."
    exit 1
fi

echo "Checking application signature..."

if ! codesign --verify --deep --strict "$APP_PATH"; then
    echo "ERROR: Application signature is invalid."
    echo "The original application ZIP may be damaged."
    exit 1
fi

echo "Installing complete application..."

INSTALL_DIR="$HOME/Applications"
FINAL_APP_PATH="$INSTALL_DIR/$APP_NAME"

mkdir -p "$INSTALL_DIR"

# Remove previous incomplete installation
rm -rf "$FINAL_APP_PATH"

# Copy the ENTIRE application bundle
ditto "$APP_PATH" "$FINAL_APP_PATH"

echo "Verifying installed application..."

if ! codesign --verify --deep --strict "$FINAL_APP_PATH"; then
    echo "ERROR: Installed application failed verification."
    rm -rf "$FINAL_APP_PATH"
    exit 1
fi

echo "Adding Microsoft Edge to Dock..."

defaults write com.apple.dock persistent-apps -array-add \
"<dict>
    <key>tile-data</key>
    <dict>
        <key>file-data</key>
        <dict>
            <key>_CFURLString</key>
            <string>$FINAL_APP_PATH</string>
            <key>_CFURLStringType</key>
            <integer>0</integer>
        </dict>
    </dict>
</dict>"

killall Dock

echo "Installation complete!"

open "$FINAL_APP_PATH"
