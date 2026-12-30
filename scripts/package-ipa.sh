#!/bin/bash
# Builds build/Budget.ipa for a real iPhone. It has only a placeholder signature: the installer
# (AltStore) signs it again with the owner's Apple ID, and reads the entitlements kept here.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodebuild build -project Budget.xcodeproj -scheme Budget -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build/device \
  CODE_SIGNING_ALLOWED=NO CURRENT_PROJECT_VERSION="${BUILD_NUMBER:-1}"

rm -rf build/ipa build/Budget.ipa
mkdir -p build/ipa/Payload
cp -R build/device/Build/Products/Release-iphoneos/Budget.app build/ipa/Payload/
app=build/ipa/Payload/Budget.app
for bundle in "$app/PlugIns/BudgetWidget.appex" "$app"; do
  codesign --force --sign - --entitlements build/generated/Budget.entitlements "$bundle"
  codesign -d --entitlements - --xml "$bundle" 2>/dev/null | grep -q group.com.budgetleft.app
done
(cd build/ipa && zip -qry ../Budget.ipa Payload)
ls -l build/Budget.ipa
