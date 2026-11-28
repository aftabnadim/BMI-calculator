#!/bin/bash
# Builds "BMI Calculator.app" (universal arm64 + x86_64) with the Xcode command-line tools.
set -e
cd "$(dirname "$0")"
mkdir -p build
for a in arm64 x86_64; do
  swiftc -O -parse-as-library -target $a-apple-macos13.0 Sources/CDCData.swift Sources/Logic.swift Sources/App.swift -o build/bmi_$a
done
APP="build/BMI Calculator.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create build/bmi_arm64 build/bmi_x86_64 -output "$APP/Contents/MacOS/BMICalculator"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p build/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s assets/icon.png --out build/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) assets/icon.png --out build/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --deep -s - "$APP"
echo "Built $APP"
