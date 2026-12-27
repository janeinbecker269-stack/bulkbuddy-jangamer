# Entwicklungsstand der iPhone-App

Stand: 27.12.2026 · Zweig `ios-app` · **Meilenstein 1 von 6 (Grundgerüst) und das Trainingsmodul**

Diese Datei zuerst lesen, wenn die Arbeit in einer neuen Sitzung weitergeht. Analyse und Planung: [docs/](docs/).

## Fertige Funktionen

| Nr. im Auftrag | Funktion | Stand |
|---|---|---|
| 2 | Profil mit Körperdaten | Fertig |
| 3 | Kalorien- und Makroziele, berechnet oder selbst festgelegt | Fertig |
| 4, 5 | Tagebuch mit Frühstück, Mittagessen, Abendessen, Snacks. Eintragen, ändern, löschen, rückgängig, frühere Tage | Fertig |
| 6 | Suche in 7.140 Lebensmitteln (BLS 4.0), zuletzt gegessene, eigene Lebensmittel | Fertig |
| 8 | Eigene Mahlzeiten speichern, Mahlzeit vom Vortag übernehmen (aus Meilenstein 2 vorgezogen) | Fertig |
| 9 | Gewicht mit 7-Tage-Schnitt und Tempo pro Woche | Fertig |
| 10 | Fortschrittsdiagramm für das Gewicht | Teilweise, Kalorien und Protein fehlen |
| 13 | Mahlzeitenvorschläge „Was fehlt mir noch?“, ohne KI | Fertig |
| 14 | Einstellungen: Ziel, eigene Lebensmittel, Backup, Umzug aus der Web-App, alles löschen | Fertig |

### Trainingsmodul

Plan und Rechenregeln: [docs/08-Training.md](docs/08-Training.md)

| Bereich | Stand |
|---|---|
| Bereich „Training“ mit eigenen Plänen und 6 Vorlagen: Push, Pull, Legs, Arme & Schultern, Upper Body, Full Body | Fertig |
| 231 Übungen mit Muskelgruppe, Gerät, Beschreibung und Alternative, dazu eigene Übungen | Fertig |
| Protokoll: Gewicht, Wiederholungen, RIR, Datum und Uhrzeit. Sätze hinzufügen, ändern, löschen. Übersteht das Schließen der App | Fertig |
| Vergleich mit dem letzten Mal, Rekorde, Vorschlag zur Steigerung (gilt erst nach „Übernehmen“) | Fertig |
| Diagramme je Übung: Gewicht, Wiederholungen, Volumen, geschätztes 1RM. Zwei Trainings direkt vergleichen | Fertig |
| Statistik: Volumen pro Woche, Trainingstage pro Monat, Häufigkeit, Rekorde, Training und Körpergewicht | Fertig |
| Vergangene Trainings ansehen, bearbeiten, wiederholen, löschen, als Plan speichern | Fertig |
| Training auf „Heute“, Kalorien und Makros auf „Training“, Backup mit allen Trainingsdaten | Fertig |

## Offene Aufgaben

| Nr. im Auftrag | Funktion | Was fehlt |
|---|---|---|
| 7 | Barcode-Scanner | Prüfziffer und Produktdaten sind fertig und getestet. Kamera, Abfrage und Bildschirm fehlen |
| 12 | Individuelle Empfehlungen | Noch nicht begonnen |
| 1 | Registrierung und Login | Geplant. Braucht ein Supabase-Konto |
| 11 | KI-Ernährungscoach | Geplant. Braucht den Server aus Nr. 1 und einen kostenpflichtigen API-Schlüssel |
| – | Foto-Schätzung wie in der Web-App | Noch nicht begonnen |

## Bekannte Fehler und Grenzen

Keine bekannten Fehler in den getesteten Abläufen. Grenzen:

- **Noch nie auf einem echten iPhone gelaufen**, nur im Simulator.
- Nicht automatisch getestet: Backup über die Dateiauswahl sichern und einspielen. Das Umwandeln der Daten selbst ist getestet.
- Nicht geprüft: große Schrift, VoiceOver von Hand. Die automatische Prüfung der Barrierefreiheit deckt Heute, Training und das laufende Training ab.
- Nur helles Design und nur Deutsch.
- Training: Das Antippen der Diagramme und der Vergleich frei gewählter Trainings sind gebaut, aber nicht automatisch getestet. Einen Pausentimer gibt es nicht.
- Das Laden von 450 Trainings (rund 3 Jahre) dauert auf den langsamen Test-Macs etwa 4 bis 5 Sekunden. Auf einem echten iPhone ist es noch nicht gemessen.
- Die Test-Macs von GitHub schwanken stark im Tempo. Meldet ein Lauf „Nach … s abgebrochen“ oder „Runner“, zuerst neu starten und dann erst in der App suchen.

## Testergebnisse

Letzter vollständiger Lauf: 27.12.2026, [Protokoll](https://github.com/janeinbecker269-stack/bulkbuddy-jangamer/actions/runs/52043235491)

| Prüfung | Ergebnis |
|---|---|
| Rechenkern (Linux und Mac): Ernährung, Vergleich mit der Web-App, Training | 48 von 48 bestanden |
| Datenbank: speichern, ändern, Umzug aus der Web-App, Training über einen Neustart hinweg, alles löschen | 8 von 8 bestanden |
| Bedienung im Simulator, iOS 26 (iPhone 17) | 10 von 10 bestanden |
| Bau für ein echtes iPhone (unsigniert) | Erfolgreich |
| Bedienung und Datenbank im Simulator, iOS 18.6 (iPhone 16 und kleines iPhone SE) | Wiederholung läuft. Davor 9 von 10 Abläufen und 8 von 8 Datenbanktests bestanden, der zehnte ist angepasst |
| Web-App (unverändert), liest auch Backups mit Trainingsdaten vom iPhone | 87 von 87 bestanden |

Die 10 Abläufe: erster Start mit Altersgrenze, Tagebuch mit Neustart der App, Vorschlag und eigenes Lebensmittel, Gewicht, Profil mit Löschen, Barrierefreiheit (Heute, Training, laufendes Training), Training von der Vorlage bis zur Statistik mit Neustart, eigene Übung und eigener Plan, vergangenes Training ändern, löschen und zurückholen, Übungen verschieben, ersetzen und entfernen und ein Training verwerfen.

## Nächste Entwicklungsschritte

1. Barcode-Scanner fertigstellen
2. App auf dem eigenen iPhone installieren und ausprobieren
3. Diagramme für Kalorien und Protein, Empfehlung zur Zielanpassung

## So geht es weiter (für neue Sitzungen)

- **Nie auf `main` pushen** ohne Zustimmung: Das veröffentlicht sofort die Web-App.
- Rechenkern testen (auch unter Linux): `swift test --package-path ios/BulkBuddyCore`
- App bauen und testen: Push auf `ios-app` startet `.github/workflows/ios.yml`. Ergebnisse und Bildschirmfotos stehen im Protokoll des Laufs (Zeilen mit `SHOT`, Base64).
- Mac mit Xcode vorhanden: `ios/tools/xcodegen.sh` ausführen, dann `ios/BulkBuddy.xcodeproj` öffnen.
- Katalog, Ideen, Übungstexte (`ios/tools/exercise-details.txt`) oder Trainingsvorlagen (`ios/tools/plans.txt`) geändert: im Ordner `app` `node tools/export-ios.mjs` ausführen, dann beide Testreihen.
- iOS 18 wird erst getestet, wenn iOS 26 bestanden ist. Es läuft auf `macos-15-intel`, weil iOS 18 dort schon installiert ist. Nachladen auf `macos-26-intel` war so langsam, dass Apples Testprogramm nicht startete.
- Steht „[nur iOS 18]“ in der Commit-Nachricht, wird iOS 26 übersprungen. Nur für Änderungen am Testablauf benutzen.
- Vor den Tests öffnet `ios/tools/start.sh` die App ohne Testprogramm und fotografiert sie. So lässt sich ein Fehler der App von einem Fehler des Test-Macs unterscheiden.
- Intel-Macs statt `macos-26` und `macos-15`, weil dort am 26. und 27.12.2026 über 10 Minuten lang kein Rechner frei wurde. Beide sind kostenlos. Rechner mit `-large` oder `-xlarge` kosten Geld und werden nicht benutzt.
