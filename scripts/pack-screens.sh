#!/bin/bash
# Wraps screens/index.html as build/screens.json, for the app bundle and for updates.
# The version is the time of the last commit that changed the page. Needs the full git history.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
# Raise "needs" with ScreenHost.bridgeVersion when the page relies on something older installs lack.
jq -n --rawfile html screens/index.html --argjson version "$(git log -1 --format=%ct -- screens/index.html)" \
  '{version: $version, needs: 1, html: $html}' > build/screens.json
