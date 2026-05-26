#!/bin/bash

set -e

PROJECT_DIR="/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/Nigel.app"

PYTHON_DIR="$PROJECT_DIR/External/scrabble-python"

echo "=== Building Nigel ==="

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SOURCES=()
while IFS= read -r -d '' file; do
    SOURCES+=("$file")
done < <(find "$PROJECT_DIR/ScrabbleMac" -name "*.swift" -not -path "*/._*" -print0 | sort -z)

echo "Found ${#SOURCES[@]} Swift source files"

echo "Generating app icon from source image..."
swift "$PROJECT_DIR/Scripts/generate_icon_from_image.swift" 2>&1

echo "Compiling Swift sources..."

swiftc \
    -target arm64-apple-macosx14.0 \
    -sdk "$(xcrun --show-sdk-path --sdk macosx)" \
    -framework SwiftUI \
    -framework Combine \
    -framework Foundation \
    -framework AppKit \
    -framework CoreGraphics \
    -parse-as-library \
    -o "$BUILD_DIR/Nigel" \
    "${SOURCES[@]}" \
    2>&1

BUILD_RESULT=$?

if [ $BUILD_RESULT -eq 0 ]; then
    echo "=== Build succeeded! ==="
    
    mkdir -p "$APP_BUNDLE/Contents/MacOS"
    mkdir -p "$APP_BUNDLE/Contents/Resources"
    mkdir -p "$APP_BUNDLE/Contents/Frameworks"
    
    cp "$BUILD_DIR/Nigel" "$APP_BUNDLE/Contents/MacOS/Nigel"
    cp "$APP_BUNDLE/Contents/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns" 2>/dev/null || cp "$PROJECT_DIR/ScrabbleMac/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
    
    cat > "$APP_BUNDLE/Contents/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>Nigel</string>
    <key>CFBundleIdentifier</key>
    <string>ai.nigel.app</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Nigel</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.9.3</string>
    <key>CFBundleVersion</key>
    <string>0.9.3</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSMainStoryboardFile</key>
    <string></string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.boardGames</string>
</dict>
</plist>
PLIST

    cp -R "$PROJECT_DIR/ScrabbleMac/Data" "$APP_BUNDLE/Contents/Resources/Data" 2>/dev/null || true

    # Copy Python engine files
    if [ -d "$PYTHON_DIR" ]; then
        mkdir -p "$APP_BUNDLE/Contents/Resources/scrabble-python"
        cp "$PYTHON_DIR/scrabble.py" "$APP_BUNDLE/Contents/Resources/scrabble-python/"
        cp "$PYTHON_DIR/game.py" "$APP_BUNDLE/Contents/Resources/scrabble-python/"
        cp "$PYTHON_DIR/nigel_bridge.py" "$APP_BUNDLE/Contents/Resources/scrabble-python/"
        cp "$PYTHON_DIR/dictionary.txt" "$APP_BUNDLE/Contents/Resources/scrabble-python/"
        
        # Copy Python dependencies if they exist
        if [ -d "$PYTHON_DIR/python_deps" ]; then
            cp -R "$PYTHON_DIR/python_deps" "$APP_BUNDLE/Contents/Resources/scrabble-python/"
            echo "  -> Copied Python dependencies"
        fi
        echo "  -> Copied Python engine"
    fi

    # Copy Bun analysis bridge
    BUN_BRIDGE_DIR="$PROJECT_DIR/External/scrabble-solver"
    if [ -d "$BUN_BRIDGE_DIR" ]; then
        mkdir -p "$APP_BUNDLE/Contents/Resources/scrabble-solver"
        cp "$BUN_BRIDGE_DIR/analyze_bridge.ts" "$APP_BUNDLE/Contents/Resources/scrabble-solver/"
        cp "$BUN_BRIDGE_DIR/twl06.txt" "$APP_BUNDLE/Contents/Resources/scrabble-solver/"
        cp "$BUN_BRIDGE_DIR/package.json" "$APP_BUNDLE/Contents/Resources/scrabble-solver/"
        if [ -d "$BUN_BRIDGE_DIR/node_modules" ]; then
            cp -R "$BUN_BRIDGE_DIR/node_modules" "$APP_BUNDLE/Contents/Resources/scrabble-solver/"
            echo "  -> Copied Bun bridge with node_modules"
        fi
    fi
    
    echo "=== App bundle created! ==="
    echo "=== Path: $APP_BUNDLE ==="
    echo "=== Run with: open \"$APP_BUNDLE\" ==="
else
    echo "=== Build failed ==="
    exit 1
fi
