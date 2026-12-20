#!/bin/bash
set -Eeuo pipefail

# ==========================================
# STEAM MAC INSTALLER
# ==========================================

RED='\033[1;31m'
GRN='\033[1;32m'
BLU='\033[1;34m'
CYAN='\033[1;36m'
NC='\033[0m'

info() { echo -e "${BLU}$1${NC}"; }
success() { echo -e "${GRN}✓ $1${NC}"; }
error() { echo -e "${RED}ERROR: $1${NC}" >&2; }

if [ "$(uname -s)" != "Darwin" ]; then
    error "This installer requires macOS."
    exit 1
fi

INSTALL_DIR="$HOME/Applications"
FINAL_APP="$INSTALL_DIR/sm.app"
TEMP_APP="$INSTALL_DIR/sm-install-temp.app"

ZIP="/tmp/Steam.zip"
EXTRACT="/tmp/SteamExtract"
LOG="/tmp/sm.log"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/q4orvsqq0x455f6q51pdt/Steam.app.zip?rlkey=80mfedn4pdna8skpovn1zcp10&st=n6x0cnyg&dl=1"

mkdir -p "$INSTALL_DIR"

trap 'error "Installation failed at line $LINENO"' ERR

echo ""
echo -e "${CYAN}==========================================${NC}"
echo -e "${CYAN}       Steam Mac Installer${NC}"
echo -e "${CYAN}==========================================${NC}"
echo ""

# ==========================================
# CLEAN
# ==========================================

info "Cleaning temporary files..."

rm -rf "$ZIP" "$EXTRACT" "$TEMP_APP"

# ==========================================
# DOWNLOAD
# ==========================================

info "Downloading Steam..."

curl -fL --show-error --progress-bar \
    "$DOWNLOAD_URL" -o "$ZIP"

# ==========================================
# VALIDATE
# ==========================================

info "Validating Steam download..."

if ! file "$ZIP" | grep -q "Zip archive data"; then
    error "Invalid ZIP download."
    exit 1
fi

unzip -tq "$ZIP"

# ==========================================
# EXTRACT
# ==========================================

info "Extracting Steam..."

mkdir -p "$EXTRACT"
ditto -x -k "$ZIP" "$EXTRACT"

APP="$EXTRACT/Steam.app"
PLIST="$APP/Contents/Info.plist"

if [ ! -f "$PLIST" ]; then
    error "Steam.app was not found."
    exit 1
fi

# ==========================================
# READ ORIGINAL INFO.PLIST
# ==========================================

EXECUTABLE=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST"
)

BUNDLE_ID=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" "$PLIST"
)

VERSION=$(
    /usr/libexec/PlistBuddy \
    -c "Print :CFBundleVersion" "$PLIST" 2>/dev/null || echo "Unknown"
)

echo ""
echo "Steam version: $VERSION"
echo "Original executable: $EXECUTABLE"
echo "Original bundle ID: $BUNDLE_ID"

if [ ! -f "$APP/Contents/MacOS/$EXECUTABLE" ]; then
    error "Steam executable is missing."
    exit 1
fi

# ==========================================
# CHECK SIGNATURE
# ==========================================

info "Checking Steam signature..."

if codesign --verify --deep --strict "$APP" 2>/dev/null; then
    success "Steam signature verified."
else
    error "Steam signature verification failed."
    echo "The original app will not be modified."
fi

# ==========================================
# CHECK ICPSERVER / IPCSERVER
# ==========================================

info "Checking Steam helper components..."

find "$APP" -type f \
    \( -iname '*icpserver*' -o -iname '*ipcserver*' \) \
    -print

# ==========================================
# COPY
# ==========================================

info "Copying Steam..."

ditto "$APP" "$TEMP_APP"

if [ ! -f "$TEMP_APP/Contents/Info.plist" ]; then
    error "Application copy failed."
    exit 1
fi

# ==========================================
# INSTALL
# ==========================================

info "Installing as sm.app..."

rm -rf "$FINAL_APP"
mv "$TEMP_APP" "$FINAL_APP"

# Keep Steam's original executable, metadata,
# frameworks, helpers and signature intact.

# ==========================================
# CREATE LAUNCHER
# ==========================================

info "Creating launch_sm..."

LAUNCHER="$INSTALL_DIR/launch_sm"

cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/bin/bash

APP="$HOME/Applications/sm.app"
LOG="/tmp/sm.log"

echo "Starting Steam: $(date)" >> "$LOG"

if [ ! -d "$APP" ]; then
    echo "sm.app not found." >> "$LOG"
    exit 1
fi

exec open "$APP" >> "$LOG" 2>&1
LAUNCHER_EOF

chmod +x "$LAUNCHER"

# ==========================================
# CREATE SH LAUNCHER
# ==========================================

SH_LAUNCHER="$INSTALL_DIR/Steam Installer.sh"

cat > "$SH_LAUNCHER" <<'SH_EOF'
#!/bin/bash
exec "$HOME/Applications/launch_sm" "$@"
SH_EOF

chmod +x "$SH_LAUNCHER"

# ==========================================
# VERIFY
# ==========================================

info "Verifying installation..."

test -f "$FINAL_APP/Contents/Info.plist"
test -f "$FINAL_APP/Contents/MacOS/$EXECUTABLE"

rm -rf "$ZIP" "$EXTRACT"

success "Steam installed successfully."

echo ""
echo "Application: $FINAL_APP"
echo "Launcher: $LAUNCHER"
echo "SH launcher: $SH_LAUNCHER"
echo ""

# ==========================================
# LAUNCH
# ==========================================

info "Launching Steam..."

"$LAUNCHER"

echo ""
echo -e "${GRN}==========================================${NC}"
echo -e "${GRN}              DONE${NC}"
echo -e "${GRN}==========================================${NC}"
