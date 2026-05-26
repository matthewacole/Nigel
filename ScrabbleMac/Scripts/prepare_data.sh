#!/bin/bash

set -e

APP_SUPPORT_DIR="$HOME/Library/Application Support/ScrabbleMac"
DATA_DIR="$APP_SUPPORT_DIR/data"
RESOURCES_DIR="$(dirname "$0")/../ScrabbleMac/Data"

echo "Setting up ScrabbleMac data files..."

mkdir -p "$DATA_DIR/layouts"
mkdir -p "$DATA_DIR/letterdistributions"
mkdir -p "$DATA_DIR/lexica"
mkdir -p "$DATA_DIR/strategy"

if [ -f "$RESOURCES_DIR/standard.txt" ]; then
    cp "$RESOURCES_DIR/standard.txt" "$DATA_DIR/layouts/"
    echo "  Copied standard board layout"
fi

if [ -f "$RESOURCES_DIR/english.csv" ]; then
    cp "$RESOURCES_DIR/english.csv" "$DATA_DIR/letterdistributions/"
    echo "  Copied English letter distribution"
fi

if [ -f "$RESOURCES_DIR/CSW21_words.txt" ]; then
    cp "$RESOURCES_DIR/CSW21_words.txt" "$DATA_DIR/"
    echo "  Copied CSW21 word list"
fi

echo "Data setup complete."
echo "Data directory: $DATA_DIR"