#!/bin/sh
# Turns build/bloodview into build/Bloodview.app and build/Bloodview-mac.zip. Run on a Mac.
set -eu
cd "$(dirname "$0")/.."
app=build/Bloodview.app
rm -rf "$app" build/bloodview.iconset
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/bloodview.iconset
cp build/bloodview "$app/Contents/MacOS/bloodview"
cp mac/Info.plist "$app/Contents/Info.plist"
version=$(sed -n 's/^ *version: "\(.*\)".*/\1/p' package.blood)
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
for n in 16 32 128 256 512; do
    sips -z $n $n assets/bloodview.png --out "build/bloodview.iconset/icon_${n}x${n}.png" >/dev/null
    d=$((n * 2))
    sips -z $d $d assets/bloodview.png --out "build/bloodview.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns build/bloodview.iconset -o "$app/Contents/Resources/bloodview.icns"
# Signed for this machine only: Apple chips refuse to run unsigned programs.
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" build/Bloodview-mac.zip
