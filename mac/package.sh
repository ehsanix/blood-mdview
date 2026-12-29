#!/bin/sh
# Turns build/bloodview into build/Bloodview.app and build/Bloodview-mac.zip. Run on a Mac.
# `package.sh full` does the same with build/bloodview-full.
set -eu
cd "$(dirname "$0")/.."
if [ "${1:-}" = full ]; then
    bin=bloodview-full name="Bloodview Full" id=app.bloodview.full zip=Bloodview-Full-mac.zip
else
    bin=bloodview name=Bloodview id=app.bloodview.viewer zip=Bloodview-mac.zip
fi
app="build/$name.app"
rm -rf "$app" build/bloodview.iconset "build/$zip"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/bloodview.iconset
cp "build/$bin" "$app/Contents/MacOS/$bin"
cp mac/Info.plist "$app/Contents/Info.plist"
version=$(sed -n 's/^ *version: "\(.*\)".*/\1/p' package.blood)
set_key() { plutil -replace "$1" -string "$2" "$app/Contents/Info.plist"; }
set_key CFBundleShortVersionString "$version"
set_key CFBundleName "$name"
set_key CFBundleDisplayName "$name"
set_key CFBundleIdentifier "$id"
set_key CFBundleExecutable "$bin"
for n in 16 32 128 256 512; do
    sips -z $n $n assets/bloodview.png --out "build/bloodview.iconset/icon_${n}x${n}.png" >/dev/null
    d=$((n * 2))
    sips -z $d $d assets/bloodview.png --out "build/bloodview.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns build/bloodview.iconset -o "$app/Contents/Resources/bloodview.icns"
# Signed for this machine only: Apple chips refuse to run unsigned programs.
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" "build/$zip"
