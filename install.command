```bash
#!/bin/bash
set -e

APP_NAME="Microsoft Edge.app"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

TEMP_DIR="$(mktemp -d)"
DEST="$HOME/Applications"
FINAL_APP_PATH="$DEST/$APP_NAME"

cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

mkdir -p "$DEST"

echo "Downloading Microsoft Edge..."
curl -fL "$ZIP_URL" -o "$TEMP_DIR/app.zip"

echo "Extracting app..."
unzip -q "$TEMP_DIR/app.zip" -d "$TEMP_DIR"

APP_PATH="$(find "$TEMP_DIR" -name "$APP_NAME" -type d -print -quit)"

if [ -z "$APP_PATH" ]; then
    echo "ERROR: Could not find $APP_NAME inside the ZIP."
    exit 1
fi

echo "Installing complete app..."
rm -rf "$FINAL_APP_PATH"
ditto "$APP_PATH" "$FINAL_APP_PATH"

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
```
