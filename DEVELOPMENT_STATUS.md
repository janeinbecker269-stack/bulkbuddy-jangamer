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

### Design-Überarbeitung (Version 0.2.0)

Berechnungen, Datenbank und Trainingsregeln sind unverändert. Geändert wurden nur Oberfläche und Bedienung.

| Bereich | Änderung |
|---|---|
| Grundlage | Alle Farben mit heller und dunkler Fassung in `Assets.xcassets`, Schriften, Abstände, Karten und Knöpfe zentral in `DesignSystem/Theme.swift` und `Components.swift` |
| Dunkelmodus | Folgt der Einstellung des iPhones |
| Große Schrift | Zeilen brechen ab den Bedienungshilfen-Größen untereinander um (`AdaptiveRow`), Zierelemente fallen weg |
| Heute | Wochenleiste mit direktem Sprung auf den Tag, große Restkalorien mit Ring, Makros in festen Farben, alles in einer Karte |
| Eintragen | Zuletzt gegessene Lebensmittel mit einem Tippen auf Plus, mit „Rückgängig“. Der Knopf „Eintragen“ bleibt unten stehen |
| Training | Eigene Pläne zuerst, Vorlagen einklappbar, Bestwerte direkt sichtbar |
| Laufendes Training | Zeit, Sätze, Volumen und Fortschrittsbalken bleiben oben stehen, der nächste offene Satz ist hervorgehoben |
| Fortschritt | Rekorde vor den Diagrammen, Gewicht in einer kompakten Karte eintragen |

## Sicherheit und Installation auf dem iPhone

- Gesamter Git-Verlauf geprüft (27.12.2026): keine Schlüssel, keine Passwörter, keine Backups oder Datenbanken. Eine private Mailadresse steht nur in den Metadaten des ersten Commits.
- Die App baut keine Internetverbindung auf und schreibt keine Protokolle. Beispieldaten für Tests stehen nur in `#if DEBUG` und fehlen in der Release-Version. Das prüft `ios/tools/release-check.sh` bei jedem Lauf.
- Die App-Datei baut `.github/workflows/app-datei.yml`, ausgelöst durch eine Markierung `iphone-…` und **nur in einem privaten Projekt**.
- Anleitung für Windows und Sideloadly: [docs/09-Installation-iPhone.md](docs/09-Installation-iPhone.md)
- **Offen:** Das Projekt ist noch öffentlich. Beim Umstellen geht die Web-App auf einem kostenlosen GitHub-Konto offline, und die Mac-Testzeit wird knapp. Deshalb zuerst alle Tests, dann umstellen, dann die Datei bauen.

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
- Nicht geprüft: VoiceOver von Hand und die iPhone-Einstellung „Größerer Text“ bei der Anzeigegröße (Zoom). Die automatische Prüfung der Barrierefreiheit deckt Heute, Training und das laufende Training ab.
- Nur Deutsch.
- Training: Das Antippen der Diagramme und der Vergleich frei gewählter Trainings sind gebaut, aber nicht automatisch getestet. Einen Pausentimer gibt es nicht.
- Das Laden von 450 Trainings (rund 3 Jahre) dauert auf den langsamen Test-Macs etwa 2 bis 7 Sekunden. Auf einem echten iPhone ist es noch nicht gemessen.
- Die Test-Macs von GitHub schwanken stark im Tempo. Meldet ein Lauf „Nach … s abgebrochen“ oder „Runner“, zuerst neu starten und dann erst in der App suchen.

## Testergebnisse

App-Stand 0.2.0 nach der Design-Überarbeitung (Commit 8f26d26, App-Code seitdem unverändert), 27.12.2026, [Protokoll](https://github.com/janeinbecker269-stack/bulkbuddy-jangamer/actions/runs/52163683994)

| Prüfung | Ergebnis |
|---|---|
| Rechenkern (Linux und Mac): Ernährung, Vergleich mit der Web-App, Training | 48 von 48 bestanden |
| Datenbank: speichern, ändern, Umzug aus der Web-App, Training über einen Neustart hinweg, alles löschen | 8 von 8 bestanden |
| Bedienung im Simulator, iOS 26 (iPhone 17) | 10 von 10 bestanden |
| Dunkelmodus und große Schrift, iOS 26 (iPhone 17 Pro Max) | 2 von 2 bestanden |
| Bau für ein echtes iPhone (unsigniert) und Prüfung der Release-Version | Erfolgreich |
| Kleines iPhone SE, iOS 26: alle Abläufe außer Tagebuch und Datenbank, dazu Dunkelmodus und große Schrift | 11 von 11 bestanden, [Protokoll](https://github.com/janeinbecker269-stack/bulkbuddy-jangamer/actions/runs/52185182319) |
| iOS 27.2 (iPhone 17) | **Noch nicht geprüft**, GitHub hatte am 27.12.2026 trotz mehrerer Versuche keinen freien Mac dafür (Aufgabe `neu`) |
| Neues Design auf iOS 18 | **Noch nicht geprüft**, GitHub hatte am 27.12.2026 keinen freien Mac. Der Stand vor dem neuen Design (0.1) hatte auf iOS 18.6 alles bestanden |
| Web-App (unverändert), liest auch Backups mit Trainingsdaten vom iPhone | 87 von 87 bestanden |

Aufgefallen und geklärt:

- Bei großer Schrift verdeckte der Hinweis „… eingetragen“ den Knopf „Snacks“. In der App behoben.
- Der Test für das eigene Lebensmittel hing an einem Hinweis, der nur 2,5 Sekunden zu sehen ist, und danach an der Uhrzeit: Nach 22 Uhr schlägt die App „Snacks“ statt „Abendessen“ vor. Beides im Test behoben.
- Die Prüfung der Barrierefreiheit lief auf dem iPhone SE zweimal in eine Zeitüberschreitung und bestand zweimal mit gleichem oder fast gleichem App-Stand. Sie lief immer direkt nach dem Start des Simulators, jetzt läuft sie später.

Die 12 Abläufe: erster Start mit Altersgrenze, Tagebuch mit Neustart der App, Vorschlag und eigenes Lebensmittel, Gewicht, Profil mit Löschen, Barrierefreiheit (Heute, Training, laufendes Training), Training von der Vorlage bis zur Statistik mit Neustart, eigene Übung und eigener Plan, vergangenes Training ändern, löschen und zurückholen, Übungen verschieben, ersetzen und entfernen und ein Training verwerfen, alle Hauptbildschirme im Dunkelmodus, alle Hauptbildschirme mit großer Schrift.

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
- iOS 18 wird erst getestet, wenn iOS 26 auf dem iPhone 17 bestanden ist. Es läuft auf `macos-15` und `macos-15-intel`, weil iOS 18 dort schon installiert ist. Nachladen auf `macos-26-intel` war so langsam, dass Apples Testprogramm nicht startete.
- Das Test-iPhone hat die neueste iOS-Version. Deshalb gibt es die Aufgabe `neu` auf `xcode-27` (iOS 27.2, kostenloser Standardrechner). „[nur iOS 27]“ in der Commit-Nachricht startet nur diese Aufgabe, „[nur klein und neu]“ zusätzlich das iPhone SE. `app-datei.yml` baut auf `macos-26-intel`, weil dort alles getestet ist und meist ein Mac frei wird. iOS 18 ist für die eigene Installation nicht nötig, aber vor einer Veröffentlichung.
- Tests prüfen gespeicherte Daten, nicht kurze Hinweise: Ein Hinweis ohne „Rückgängig“ verschwindet nach 2,5 Sekunden, das ist für langsame Test-Macs zu kurz.
- Das kleine iPhone SE läuft zusätzlich mit iOS 26 (Aufgabe `klein`), damit der kleinste Bildschirm auch ohne freie iOS-18-Macs geprüft ist.
- Steht „[nur iOS 18]“ in der Commit-Nachricht, wird iOS 26 übersprungen. Nur für Änderungen am Testablauf benutzen.
- Vor den Tests öffnet `ios/tools/start.sh` die App ohne Testprogramm und fotografiert sie. So lässt sich ein Fehler der App von einem Fehler des Test-Macs unterscheiden.
- Für iOS 26 Intel-Macs statt `macos-26`, weil dort am 26. und 27.12.2026 über 10 Minuten lang kein Rechner frei wurde. Alle drei Arten sind für öffentliche Projekte kostenlos. Rechner mit `-large` oder `-xlarge` kosten Geld und werden nicht benutzt.
