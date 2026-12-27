# 9. BulkBuddy auf dem eigenen iPhone installieren (Windows, kostenlos)

Dauer: beim ersten Mal etwa 30 Minuten, danach wenige Minuten.

## Was du brauchst

- Windows-PC (am besten Windows 10 oder 11) und das USB-Ladekabel deines iPhones
- iPhone mit **iOS 18 oder neuer**. Nachsehen: Einstellungen → Allgemein → Info → iOS-Version
- Eine Apple-ID (Apple Account). Kostenlos reicht
- Die Datei `BulkBuddy.ipa`

## Gut zu wissen

- **Die App läuft 7 Tage.** Danach installierst du sie mit derselben Apple-ID noch einmal darüber. Deine Daten bleiben dabei erhalten. Das ist eine Regel von Apple für kostenlose Konten.
- **Lösch die App nicht vom iPhone, um sie zu erneuern.** Beim Löschen gehen alle Einträge verloren. Mach vorher in BulkBuddy ein Backup: Profil → Backup.
- Mit einer kostenlosen Apple-ID gehen höchstens 3 solche Apps gleichzeitig.
- Sideloadly ist kein Programm von Apple. Du gibst dort deine Apple-ID ein. Laut Hersteller gehen die Zugangsdaten nur an Apple, von außen prüfen lässt sich das nicht. Wer vorsichtig sein will, legt sich auf account.apple.com kostenlos eine zweite Apple-ID nur dafür an. Auf dem iPhone selbst bleibt deine normale angemeldet.

## Schritt 1: Programme auf dem PC installieren

1. Sind iTunes oder iCloud schon aus dem **Microsoft Store** installiert? Dann zuerst entfernen: Start → Einstellungen → Apps → Installierte Apps. Sideloadly funktioniert nur mit den Versionen von der Webseite.
2. Öffne <https://sideloadly.io>. Dort sind die passenden Webversionen von **iTunes** und **iCloud** verlinkt. Installiere beide. iTunes gibt es auch direkt bei Apple: <https://www.apple.com/itunes/download/win64>
3. Lade auf derselben Seite **Sideloadly** für Windows (64 Bit) und installiere es. Lade es nur von dieser Adresse.
4. Starte den PC neu.

## Schritt 2: iPhone verbinden

1. iPhone mit dem Kabel an den PC anschließen und entsperren.
2. Auf dem iPhone bei „Diesem Computer vertrauen?“ auf **Vertrauen** tippen und den Code eingeben.
3. iTunes öffnen. Oben links erscheint ein kleines iPhone-Symbol. Dann stimmt die Verbindung.

## Schritt 3: BulkBuddy installieren

1. `BulkBuddy.ipa` auf den PC laden: auf GitHub anmelden → Projekt `bulkbuddy-jangamer` → **Actions** → links **App-Datei** → oberster Lauf → ganz unten bei „Artifacts“ auf **BulkBuddy-iPhone** klicken. Es kommt eine ZIP-Datei an: Rechtsklick → „Alle extrahieren“. Die Datei liegt dort 14 Tage, hebe sie deshalb auf dem PC auf.
2. **Sideloadly** öffnen. Unter „iDevice“ steht dein iPhone.
3. `BulkBuddy.ipa` in das Feld links ziehen.
4. Unter „Apple ID“ deine Apple-ID eintragen und auf **Start** klicken.
5. Passwort eingeben. Danach zeigt das iPhone einen sechsstelligen Code, den du am PC eingibst.
6. Warten, bis unten „Done“ steht.

## Schritt 4: iPhone freischalten (nur beim ersten Mal)

1. Einstellungen → Allgemein → **VPN und Geräteverwaltung** → deine Apple-ID antippen → **Vertrauen**.
2. Einstellungen → Datenschutz & Sicherheit → ganz unten **Entwicklermodus** → einschalten → Neustart bestätigen. Nach dem Neustart noch einmal **Einschalten** tippen und den Code eingeben. Der Punkt erscheint erst, nachdem Schritt 3 gelaufen ist.
3. BulkBuddy öffnen.

## Alle 7 Tage: erneuern

iPhone anschließen, Sideloadly öffnen, dieselbe Datei, **dieselbe Apple-ID**, Start. Die Einträge bleiben erhalten.

Sideloadly kann das auch automatisch: Der Hintergrunddienst erneuert die App, wenn das iPhone per Kabel oder über das WLAN mit dem laufenden PC verbunden ist.

## Wenn etwas nicht klappt

| Meldung oder Problem | Lösung |
|---|---|
| Unter „iDevice“ steht nichts | iPhone entsperren, „Vertrauen“ tippen, anderes Kabel oder anderer USB-Anschluss. iTunes darf nicht aus dem Microsoft Store sein |
| „Nicht vertrauenswürdiger Entwickler“ | Schritt 4, Punkt 1 |
| „Entwicklermodus erforderlich“ | Schritt 4, Punkt 2 |
| „App ist nicht mehr verfügbar“ oder sie schließt sich sofort | Die 7 Tage sind um. Neu installieren wie oben, nicht löschen |
| Meldung über höchstens 3 Apps | Eine andere so installierte App entfernen |
| Anmeldung schlägt fehl | Passwort auf account.apple.com prüfen, dort einmal anmelden und offene Hinweise bestätigen. App-spezifische Passwörter gehen mit kostenlosen Konten nicht |

## Für die Entwicklung

- Die Datei baut `.github/workflows/app-datei.yml`, sobald eine Markierung `iphone-…` hochgeladen wird. Der Bau startet nur, wenn das GitHub-Projekt **privat** ist.
- `ios/tools/release-check.sh` prüft die fertige App vorher auf Testdaten, Schlüssel und private Adressen.
- Die Datei ist unsigniert. Erst Sideloadly signiert sie auf dem PC. Apple-ID und Zertifikate kommen nie zu GitHub.

Quellen: [Sideloadly-FAQ](https://sideloadly.io/faq.html), [Sideloadly-Startseite](https://sideloadly.io/), [iTunes ohne Microsoft Store (Apple-Community)](https://discussions.apple.com/thread/251930300)
