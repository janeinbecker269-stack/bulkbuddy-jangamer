#!/bin/bash
# Erzeugt BulkBuddy.xcodeproj. Feste Version mit Prüfsumme, weil Homebrew für Intel-Macs kein fertiges Paket hat.
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d)
curl -fsSL --retry 3 -o "$T/xcodegen.zip" https://github.com/yonaskolb/XcodeGen/releases/download/2.49.1/xcodegen.zip
echo "85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b  $T/xcodegen.zip" | shasum -a 256 -c
unzip -q "$T/xcodegen.zip" -d "$T"
"$T/xcodegen/bin/xcodegen" generate
