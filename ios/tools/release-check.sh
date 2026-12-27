#!/bin/bash
# release-check.sh <BulkBuddy.app>: Prüft die fertige App, bevor sie jemand bekommt.
set -euo pipefail
APP=$1; BAD=0
fail() { echo "FEHLER: $1"; BAD=1; }
PROGRAM="$APP/BulkBuddy"
# Alles Lesbare aus der App: Programm und mitgelieferte Dateien
TEXT=$(mktemp); strings -a "$PROGRAM" > "$TEXT"
find "$APP" -type f \( -name '*.json' -o -name '*.plist' -o -name '*.txt' -o -name '*.xcprivacy' \) -exec cat {} + >> "$TEXT"
grep -aqE -- '-uitest|test\.store|/Users/runner/.*Tests' "$TEXT" && fail "Testcode oder Testdaten enthalten"
grep -aqE 'sk-ant-[A-Za-z0-9]|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{20}|github_pat_|AIza[0-9A-Za-z_-]{30}|BEGIN [A-Z ]*PRIVATE KEY' "$TEXT" && fail "Schlüssel enthalten"
grep -aqE '[A-Za-z0-9._-]+@(gmail|gmx|web|outlook|hotmail|icloud|t-online)\.' "$TEXT" && fail "Private E-Mail-Adresse enthalten"
find "$APP" -name '*.sqlite' -o -name '*.store' -o -name '*.xctest' -o -name 'embedded.mobileprovision' | grep . && fail "Unerwartete Dateien enthalten"
find "$APP" -name PrivacyInfo.xcprivacy | grep -q . || fail "Datenschutzerklärung für Apple fehlt"
otool -L "$PROGRAM" | grep -q XCTest && fail "Testprogramm eingebunden"
lipo -archs "$PROGRAM" | grep -q arm64 || fail "Nicht für echte iPhones gebaut"
plutil -extract CFBundleShortVersionString raw "$APP/Info.plist"; plutil -extract MinimumOSVersion raw "$APP/Info.plist"; du -sh "$APP" | cut -f1
[ $BAD -eq 0 ] && echo "RELEASE GEPRÜFT: keine Testdaten, keine Schlüssel, keine privaten Adressen"
exit $BAD
