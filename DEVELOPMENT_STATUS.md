# Entwicklungsstand der iPhone-App

Stand: 26.12.2026 · Zweig `ios-app` · **Meilenstein 1 von 6 (Grundgerüst) und das Trainingsmodul**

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
- Nicht geprüft: große Schrift, kleine iPhones, VoiceOver von Hand. Die automatische Prüfung der Barrierefreiheit deckt nur den Heute-Bildschirm ab.
- Nur helles Design und nur Deutsch.
- Die Test-Macs von GitHub schwanken stark im Tempo. Meldet ein Lauf „Nach … s abgebrochen“ oder „Runner“, zuerst neu starten und dann erst in der App suchen.

## Testergebnisse

Letzter vollständiger Lauf: 26.12.2026, [Protokoll](https://github.com/janeinbecker269-stack/bulkbuddy-jangamer/actions/runs/51982810442)

| Prüfung | Ergebnis |
|---|---|
| Rechenkern (Linux und Mac), Vergleich mit der Web-App eingeschlossen | 21 von 21 bestanden |
| Datenbank: speichern, Umzug aus der Web-App, alles löschen | 4 von 4 bestanden |
| App-Bedienung im Simulator, iOS 26 | 6 von 6 bestanden |
| Bau für ein echtes iPhone (unsigniert) | Erfolgreich |
| Bedienung im Simulator, iOS 18 (älteste unterstützte Version) | Noch nicht abgeschlossen |
| Web-App (unverändert) | 87 von 87 bestanden |

Die 6 Abläufe: erster Start mit Altersgrenze, Tagebuch mit Neustart der App, Vorschlag und eigenes Lebensmittel, Gewicht, Profil mit Löschen, Barrierefreiheit.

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
- iOS 18 wird erst getestet, wenn iOS 26 bestanden ist. Das Laden und Starten von iOS 18 dauert auf den Test-Macs oft über 30 Minuten.
- `macos-26-intel` statt `macos-26`, weil auf die anderen Macs am 26.12.2026 über 10 Minuten lang keiner frei wurde. Beide sind kostenlos. Rechner mit `-large` oder `-xlarge` kosten Geld und werden nicht benutzt.
