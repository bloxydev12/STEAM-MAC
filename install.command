
# =========================
# LAUNCH
# =========================

echo ""
echo "=========================================="
echo "  Preparing Steam Launch..."
echo "=========================================="

chmod +x "$FINAL_APP_PATH/Contents/MacOS/$ORIGINAL_EXECUTABLE"

echo "Checking application..."
codesign --verify --deep --strict "$FINAL_APP_PATH" 2>&1 || true

echo ""
echo "Launching Steam..."

open "$FINAL_APP_PATH"

echo ""
echo "Launch requested!"
echo "Installed: $FINAL_APP_PATH"

echo ""
echo "=========================================="
echo "  Done!"
echo "=========================================="

exit 0
