#!/bin/bash
# start.sh <Simulator>: Öffnet die App ohne Testprogramm und schreibt ein Bildschirmfoto ins Protokoll.
# So ist auch dann zu sehen, ob sie startet, wenn der Test-Mac für die eigentlichen Tests zu langsam ist.
cd "$(dirname "$0")/.."
ID=app.bulkbuddy.ios
xcrun simctl install "$1" build/Build/Products/Debug-iphonesimulator/BulkBuddy.app || exit 1
for attempt in 1 2 3; do
  xcrun simctl launch "$1" $ID -uitest -reset -seed -AppleLanguages "(de)" -AppleLocale de_DE && break
  sleep 20
done
sleep 60
if xcrun simctl spawn "$1" launchctl list | grep "$ID"; then echo "APPSTART: App läuft nach 60 Sekunden"; else
  echo "APPSTART: App läuft nicht mehr"
  find ~/Library/Logs/DiagnosticReports -name 'BulkBuddy*' | head -3 | while read -r f; do head -c 6000 "$f"; done
fi
xcrun simctl io "$1" screenshot start.png && sips -Z 1100 -s format jpeg -s formatOptions 60 start.png --out start.jpg > /dev/null &&
  base64 -i start.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/SHOT 00-start-ohne-test /'
echo
xcrun simctl terminate "$1" $ID
exit 0
