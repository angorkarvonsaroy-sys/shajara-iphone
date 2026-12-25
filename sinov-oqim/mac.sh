#!/bin/bash
set -uo pipefail; cd "$(dirname "$0")"; mkdir -p natija; rm -f natija/*; : > natija/natija.txt
UDID=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
d=json.load(sys.stdin)["devices"]
for rt in sorted((r for r in d if "iOS" in r), reverse=True):
    for x in d[rt]:
        if x["name"] in ("iPhone 17","iPhone 16"): print(x["udid"]); sys.stderr.write(rt+" "+x["name"]+"\n"); sys.exit()' 2>natija/qurilma.txt)
xcrun simctl boot "$UDID" &
A=/tmp/Sinov.app; mkdir -p $A; cat > $A/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>uz.sinov.sahifa</string><key>CFBundleExecutable</key><string>Sinov</string><key>CFBundleName</key><string>Sinov</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleVersion</key><string>1</string><key>CFBundleShortVersionString</key><string>1</string><key>MinimumOSVersion</key><string>17.0</string><key>UILaunchScreen</key><dict/><key>NSCameraUsageDescription</key><string>s</string><key>NSMicrophoneUsageDescription</key><string>s</string><key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict></dict></plist>
P
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun --sdk iphonesimulator swiftc -parse-as-library -sdk "$SDK" -target "$(uname -m)-apple-ios17.0-simulator" Ilova.swift -o $A/Sinov 2>natija/swift.txt || exit 0
codesign -s - --force $A
node server.mjs >natija/server.txt 2>&1 &
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl install "$UDID" $A; for p in camera microphone; do xcrun simctl privacy "$UDID" grant $p uz.sinov.sahifa; done
sleep 12; xcrun simctl launch "$UDID" uz.sinov.sahifa
( n=0; while :; do m=$(grep -c RASM natija/natija.txt); [ "$m" -gt "$n" ] && [ "$n" -lt 1 ] && { n=$m; xcrun simctl io "$UDID" screenshot natija/ekran-$n.png >/dev/null 2>&1; }; sleep 0.3; done ) & K=$!
for _ in $(seq 160); do grep -q TUGADI natija/natija.txt && break; sleep 1; done; kill $K
[ -f natija/ekran-1.png ] || xcrun simctl io "$UDID" screenshot natija/oxir.png
for f in natija/*.png; do sips -Z 700 "$f" >/dev/null; done; exit 0
