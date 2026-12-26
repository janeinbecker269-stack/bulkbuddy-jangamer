# 2. Projektordnerstruktur

```
.github/workflows/
  veroeffentlichen.yml     Web-App testen und veröffentlichen (nur main)
  ios.yml                  iPhone-App bauen und testen (nur ios-app, veröffentlicht nichts)
app/                       Web-App (React, TypeScript)
  tools/export-ios.mjs     Überträgt Katalog, Ideen, Übungen und Referenzwerte nach ios/
docs/                      Diese Dokumente
ios/
  project.yml              Beschreibung des Xcode-Projekts
  BulkBuddy/               Die iPhone-App
    App/                   Start, Reiter, gemeinsamer Zustand
    DesignSystem/          Farben, Zahlenformat, wiederverwendbare Bausteine
    Features/              Ein Ordner pro Bereich
      Onboarding/  Today/  AddFood/  Suggestions/  Progress/  Profile/
    Models/                Datenbankmodelle
    Services/              Speichern, Laden, Backup
    Resources/             Symbol, Farben, Datenschutz-Angaben für Apple
  BulkBuddyCore/           Rechenlogik als eigenes Paket
    Sources/  Tests/
  BulkBuddyUITests/        Automatische Bedienung der App im Simulator
  tools/shots.py           Bildschirmfotos aus den Tests
DEVELOPMENT_STATUS.md      Aktueller Stand
```

Regel: Ordner entstehen erst, wenn sie gebraucht werden. Rechnen gehört nach `BulkBuddyCore`, Schreiben in die Datenbank nach `Services/DataStore.swift`.
