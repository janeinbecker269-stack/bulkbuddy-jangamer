#!/bin/bash
# Ruft xcodebuild auf und zeigt nur Fehler, Warnungen und Testergebnisse.
# Bleibt das Bauen hängen (kommt auf den Macs von GitHub vor), wird es einmal neu gestartet.
cd "$(dirname "$0")/.."
LOG=$(mktemp)

run() { # $1 = Zeitlimit in Sekunden, danach die Argumente
  local limit=$1; shift
  xcodebuild "$@" -project BulkBuddy.xcodeproj -scheme BulkBuddy -derivedDataPath build CODE_SIGNING_ALLOWED=NO > "$LOG" 2>&1 < /dev/null &
  local pid=$! start=$SECONDS
  while kill -0 $pid 2>/dev/null; do
    if [ $((SECONDS - start)) -gt "$limit" ]; then
      echo "Nach $limit s abgebrochen. Letzte Ausgabe:"; tail -5 "$LOG" | cut -c1-300
      kill $pid; sleep 3; kill -9 $pid 2>/dev/null
      return 124
    fi
    sleep 2
  done
  wait $pid
}

case "$1" in test*) LIMIT=2280 ;; *) LIMIT=480 ;; esac
run $LIMIT "$@"
STATUS=$?
if [ $STATUS -eq 124 ] && [ $LIMIT -eq 480 ]; then
  run $LIMIT "$@"
  STATUS=$?
fi
# Testprogramm ist gar nicht erst gestartet, es gibt also noch kein Testergebnis: einmal neu versuchen.
if [ $STATUS -ne 0 ] && [ $LIMIT -eq 2280 ] && grep -qE "never finished bootstrapping|failed to initialize for UI testing" "$LOG"; then
  echo "Testprogramm startete nicht, zweiter Versuch. Grund:"
  grep -A4 "Testing failed" "$LOG" | cut -c1-400
  echo "Dauer: $SECONDS s"
  rm -rf result.xcresult
  run $LIMIT "$@"
  STATUS=$?
fi
grep -E "error:|warning:|Test [Cc]ase.*(passed|failed)|✘|✔ Test|Test run with|LADEZEIT|BARRIERE|\*\* " "$LOG" | grep -vE "CoreData|appintentsmetadata" | sort -u
# Letzte Schritte vor einem fehlgeschlagenen Test
grep -B25 -E "WalkthroughTests.swift:[0-9]+: error:" "$LOG" | grep "t = " | cut -c1-200
if [ $STATUS -ne 0 ]; then tail -15 "$LOG" | cut -c1-300; fi
exit $STATUS
