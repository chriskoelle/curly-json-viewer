#!/bin/zsh
# Build JSON Peek.app and install it to ~/Applications.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Curly JSON Viewer.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Icons (only regenerated when missing)
if [[ ! -f build/AppIcon.icns || ! -f build/DocIcon.icns ]]; then
  swift src/makeicon.swift build
  iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
  iconutil -c icns build/DocIcon.iconset -o build/DocIcon.icns
  rm -rf build/AppIcon.iconset build/DocIcon.iconset
fi

swiftc -O -o "$APP/Contents/MacOS/Curly" src/main.swift

cp src/Info.plist "$APP/Contents/"
cp src/viewer.html vendor/jsonpath-plus.umd.cjs build/AppIcon.icns build/DocIcon.icns "$APP/Contents/Resources/"

codesign --force --sign - "$APP"

rm -rf /Applications/"Curly JSON Viewer.app"
cp -R "$APP" /Applications/

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
  -f /Applications/"Curly JSON Viewer.app"

echo "Installed to /Applications/Curly JSON Viewer.app"
