set -Eeuo pipefail

APP_NAME="Microsoft Edge.app"
EXECUTABLE="Microsoft Edge"
ZIP_URL="https://raw.githubusercontent.com/bloxydev12/STEAM-MAC/main/Microsoft%20Edge.app.zip"

DEST="$HOME/Applications"
@@ -21,62 +22,65 @@ echo "=================================="

mkdir -p "$DEST"

echo "Downloading Microsoft Edge..."
echo "Downloading application..."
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
    echo "ERROR: Microsoft Edge.app not found."
    exit 1
fi

echo "Checking application structure..."

PLIST="$APP_PATH/Contents/Info.plist"
EXE="$APP_PATH/Contents/MacOS/$EXECUTABLE"

echo "Checking application..."

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist is missing."
    echo "ERROR: Info.plist missing."
    exit 1
fi

EXECUTABLE=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST")

if [ ! -f "$APP_PATH/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Application executable is missing: $EXECUTABLE"
if [ ! -f "$EXE" ]; then
    echo "ERROR: Microsoft Edge executable missing."
    exit 1
fi

echo "Application executable found: $EXECUTABLE"
echo "Configuring direct executable launch..."

echo "Installing complete application..."
# Set the executable macOS launches
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $EXECUTABLE" "$PLIST"

rm -rf "$APP_DEST"
# Make executable runnable
chmod +x "$EXE"

echo "Installing application..."

rm -rf "$APP_DEST"
ditto "$APP_PATH" "$APP_DEST"

echo "Verifying installation..."
INSTALLED_EXE="$APP_DEST/Contents/MacOS/$EXECUTABLE"

if [ ! -f "$APP_DEST/Contents/Info.plist" ]; then
    echo "ERROR: Installation verification failed."
if [ ! -f "$INSTALLED_EXE" ]; then
    echo "ERROR: Executable installation failed."
    exit 1
fi

if [ ! -f "$APP_DEST/Contents/MacOS/$EXECUTABLE" ]; then
    echo "ERROR: Executable was not installed."
    exit 1
fi
chmod +x "$INSTALLED_EXE"

echo "Refreshing macOS application registration..."

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

"$LSREGISTER" -f "$APP_DEST"

echo "=================================="
echo " Installation successful!"
echo " Installation complete!"
echo "=================================="

open "$APP_DEST"
