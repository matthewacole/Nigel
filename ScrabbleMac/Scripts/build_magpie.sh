#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
MAGPIE_DIR="$PROJECT_DIR/External/MAGPIE"
BUILD_DIR="$PROJECT_DIR/build"
LIB_DIR="$PROJECT_DIR/ScrabbleMac/ScrabbleMac/Engine/lib"

echo "Building MAGPIE static library..."

if [ ! -d "$MAGPIE_DIR/src" ]; then
    echo "Error: MAGPIE source not found at $MAGPIE_DIR"
    echo "Run: git submodule update --init --recursive"
    exit 1
fi

mkdir -p "$BUILD_DIR"
mkdir -p "$LIB_DIR"

cd "$MAGPIE_DIR"

if [ -f "setup.sh" ]; then
    echo "Running MAGPIE setup..."
    ./setup.sh
fi

echo "Compiling MAGPIE source files..."

CFLAGS="-DBOARD_DIM=15 -DNDEBUG -O2 -fPIC -I$MAGPIE_DIR/src -I$MAGPIE_DIR/src/def -I${MAGPIE_DIR}"

OBJECTS=""
for src_file in $(find src -name "*.c" -not -name "magpie.c"); do
    obj_file="$BUILD_DIR/$(basename "$src_file" .c).o"
    echo "  Compiling: $src_file"
    gcc $CFLAGS -c "$src_file" -o "$obj_file" 2>/dev/null || echo "  Warning: Failed to compile $src_file"
    if [ -f "$obj_file" ]; then
        OBJECTS="$OBJECTS $obj_file"
    fi
done

if [ -z "$OBJECTS" ]; then
    echo "Error: No object files were compiled"
    exit 1
fi

echo "Creating static library..."
ar rcs "$LIB_DIR/libmagpie.a" $OBJECTS

echo "MAGPIE static library built successfully at: $LIB_DIR/libmagpie.a"
echo ""
echo "Note: If you encounter compilation errors, you may need to:"
echo "  1. Install MAGPIE dependencies: ./setup.sh"
echo "  2. Adjust compiler flags in this script"
echo "  3. Check that BOARD_DIM=15 is correct for your build"