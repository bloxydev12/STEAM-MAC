ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

TEMP_DIR="$(mktemp -d)"
DEST="$HOME/Applications"
FINAL_APP_PATH="$DEST/$APP_NAME"
ZIP_FILE="$TEMP_DIR/app.zip"

cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

mkdir -p "$DEST"

# --- DOWNLOAD ---
echo "Downloading Microsoft Edge..."
curl -fL "$ZIP_URL" -o "$TEMP_DIR/app.zip"

curl -fL --show-error "$ZIP_URL" -o "$ZIP_FILE"

# --- VALIDATE ZIP ---
echo "Checking downloaded ZIP..."

if ! file "$ZIP_FILE" | grep -q "Zip archive data"; then
    echo "ERROR: Download is not a valid ZIP."
    exit 1
fi

# --- EXTRACT ---
echo "Extracting app..."
unzip -q "$TEMP_DIR/app.zip" -d "$TEMP_DIR"

APP_PATH="$(find "$TEMP_DIR" -name "$APP_NAME" -type d -print -quit)"
mkdir -p "$TEMP_DIR/Extracted"
unzip -q "$ZIP_FILE" -d "$TEMP_DIR/Extracted"

APP_PATH="$(find "$TEMP_DIR/Extracted" \
    -name "$APP_NAME" -type d -print -quit)"

if [ -z "$APP_PATH" ]; then
    echo "ERROR: Could not find $APP_NAME inside the ZIP."
    echo "ERROR: Could not find $APP_NAME."
    exit 1
fi

# --- CHECK APP STRUCTURE ---
PLIST="$APP_PATH/Contents/Info.plist"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist is missing."
    exit 1
fi

EXECUTABLE=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST")

if [ ! -f "$APP_PATH/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: The executable listed in Info.plist is missing."
    exit 1
fi

# --- INSTALL ---
echo "Installing complete app..."

INSTALL_DIR="$HOME/Applications"
FINAL_APP_PATH="$INSTALL_DIR/$APP_NAME"

mkdir -p "$INSTALL_DIR"

rm -rf "$FINAL_APP_PATH"
ditto "$APP_PATH" "$FINAL_APP_PATH"

# --- ADD TO DOCK ---
echo "Adding Microsoft Edge to Dock..."

defaults write com.apple.dock persistent-apps -array-add \
"<dict>
    <key>tile-data</key>
@@ -50,6 +86,8 @@ defaults write com.apple.dock persistent-apps -array-add \

killall Dock

# --- FINISH ---
echo "Installation complete!"

open "$FINAL_APP_PATH"
