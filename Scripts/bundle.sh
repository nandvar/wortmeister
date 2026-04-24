#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PROJECT_DIR/build"
APP_NAME="Wortmeister"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
OLLAMA_VERSION="0.21.2"
OLLAMA_CACHE_DIR="$PROJECT_DIR/.cache/ollama-$OLLAMA_VERSION"
OLLAMA_TGZ="$PROJECT_DIR/.cache/ollama-darwin-$OLLAMA_VERSION.tgz"

echo "Assembling $APP_NAME.app..."

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

BINARY="$PROJECT_DIR/.build/$APP_NAME"
if [ ! -f "$BINARY" ]; then
    echo "Error: Binary not found at $BINARY"
    echo "Run 'make build' first."
    exit 1
fi

cp "$BINARY" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$PROJECT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/"
cp "$PROJECT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/"

if [ ! -d "$OLLAMA_CACHE_DIR" ]; then
    echo "Downloading Ollama v$OLLAMA_VERSION..."
    mkdir -p "$PROJECT_DIR/.cache"
    curl -L -o "$OLLAMA_TGZ" \
      "https://github.com/ollama/ollama/releases/download/v$OLLAMA_VERSION/ollama-darwin.tgz"
    mkdir -p "$OLLAMA_CACHE_DIR"
    tar xzf "$OLLAMA_TGZ" -C "$OLLAMA_CACHE_DIR"
    rm -f "$OLLAMA_TGZ"
fi

mkdir -p "$APP_BUNDLE/Contents/Resources/ollama-runtime"
cp -R "$OLLAMA_CACHE_DIR"/* "$APP_BUNDLE/Contents/Resources/ollama-runtime/"
chmod +x "$APP_BUNDLE/Contents/Resources/ollama-runtime/ollama"

chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

codesign --force --deep --sign - "$APP_BUNDLE" 2>/dev/null || true

echo "Built: $APP_BUNDLE"
BUNDLE_SIZE=$(du -sh "$APP_BUNDLE" | cut -f1)
echo "Bundle size: $BUNDLE_SIZE"
echo "To install: cp -R \"$APP_BUNDLE\" /Applications/"
