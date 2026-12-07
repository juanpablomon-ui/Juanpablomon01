#!/bin/bash
# Compila la app y crea "Notas Adhesivas.app" en la carpeta build/.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
BIN="$(swift build -c release --show-bin-path)/NotasAdhesivas"

APP="build/Notas Adhesivas.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/NotasAdhesivas"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

echo ""
echo "Listo: $(pwd)/$APP"
echo "Para instalarla:  cp -R \"$APP\" /Applications/"
