#!/bin/bash
# Ruft xcodebuild auf und zeigt nur Fehler, Warnungen und Testergebnisse.
# Ausgabe geht in eine Datei: Hintergrundprozesse von Xcode würden eine Pipe sonst offen halten.
cd "$(dirname "$0")/.."
LOG=$(mktemp)
xcodebuild "$@" -project BulkBuddy.xcodeproj -scheme BulkBuddy -derivedDataPath build CODE_SIGNING_ALLOWED=NO > "$LOG" 2>&1 < /dev/null
STATUS=$?
grep -E "error:|warning:|Test [Cc]ase.*(passed|failed)|✘|✔ Test|Test run with|\*\* " "$LOG" | sort -u
if [ $STATUS -ne 0 ]; then tail -15 "$LOG"; fi
exit $STATUS
