#!/bin/zsh
# Build, install, and launch Mario RPG Duo in an iOS Simulator, then screenshot.
# Usage: ios/tools/sim.sh <shot-name> [launch args...]
set -e
cd "$(dirname "$0")/.." || exit 1
D="${SIM_DEVICE_ID:-}"
if [[ -z "$D" ]]; then
  D=$(xcrun simctl list devices available | grep -m1 -E "iPhone Duo|iPhone 17 Pro|iPhone 16 Pro|iPhone 16" | grep -oE "[0-9A-F-]{36}")
fi
if [[ -z "$D" ]]; then
  echo "No available iPhone simulator found. Set SIM_DEVICE_ID=<uuid>." >&2
  exit 1
fi
xcodegen generate >/dev/null
xcodebuild -project SMRPGDuo.xcodeproj -scheme SMRPGDuo -destination "platform=iOS Simulator,id=$D" -derivedDataPath build -quiet build
xcrun simctl terminate "$D" com.shelbyklein.smrpgduo 2>/dev/null || true
xcrun simctl install "$D" build/Build/Products/Debug-iphonesimulator/SMRPGDuo.app
name=${1:-sim}; shift || true
xcrun simctl launch "$D" com.shelbyklein.smrpgduo "$@" >/dev/null
sleep 4
mkdir -p shots
xcrun simctl io "$D" screenshot --display=1 "shots/$name.png" 2>/dev/null || xcrun simctl io "$D" screenshot "shots/$name.png"
echo "Saved ios/shots/$name.png"
