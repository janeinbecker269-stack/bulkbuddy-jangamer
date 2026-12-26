# 1. Technische Gesamtarchitektur

**Grundsatz:** Alles Wichtige läuft auf dem iPhone, auch ohne Internet und ohne Konto. Ein Server kommt erst dazu, wenn eine Funktion ihn wirklich braucht (Login, Abgleich zwischen Geräten, KI).

```
┌───────────────── iPhone-App (ios/BulkBuddy) ─────────────────┐
│  Features       Bildschirme: Heute, Suche, Gewicht, Profil   │
│  DesignSystem   Farben, Knöpfe, Karten, Ring, Zahlenfelder   │
│  Services       Speichern, Backup, später Netzwerk           │
│  Models         Datenbank auf dem iPhone (SwiftData)         │
├───────────── BulkBuddyCore (eigenes Swift-Paket) ────────────┤
│  Kalorienziel, Suche, „Was fehlt mir noch?“, Gewichtstrend,  │
│  Backup-Format, Lebensmittelkatalog. Keine Oberfläche.       │
└──────────────┬──────────────────────────────┬────────────────┘
               │ geplant                      │ geplant
     Open Food Facts (Barcode)      Supabase: Login, Abgleich,
                                    Server-Funktion → KI
```

## Bausteine

| Aufgabe | Technik | Warum |
|---|---|---|
| Oberfläche | SwiftUI, ab iOS 18 | Modernes iOS-Design ohne Zusatzbibliothek |
| Daten auf dem iPhone | SwiftData | Von Apple, Suche per Index, geregelte Updates |
| Rechenlogik | Swift-Paket `BulkBuddyCore` | Lässt sich ohne iPhone und ohne Mac testen |
| Diagramme | Swift Charts | Von Apple, barrierefrei |
| Barcode (geplant) | VisionKit | Von Apple, arbeitet auf dem Gerät |
| Projektdatei | XcodeGen aus `project.yml` | Lesbar und ohne Mac änderbar |
| Bauen und Testen | GitHub Actions auf Mac-Rechnern | Kostenlos für öffentliche Projekte, kein eigener Mac nötig |

## Entscheidungen

| Nr. | Entscheidung | Begründung |
|---|---|---|
| 1 | Web-App bleibt, die iPhone-App entsteht daneben | Die Web-App läuft schon und bleibt nutzbar |
| 2 | iPhone-App liegt auf dem Zweig `ios-app` | Jede Änderung an `main` veröffentlicht sofort die Web-App |
| 3 | Swift-Tests vergleichen mit Ergebnissen der Web-App | Beide Apps müssen gleich rechnen. Referenzwerte erzeugt `app/tools/export-ios.mjs` |
| 4 | Jeder Tagebucheintrag speichert seine Nährwerte selbst | Alte Tage ändern sich nicht, wenn ein Lebensmittel geändert wird |
| 5 | Tage als fortlaufende Nummer, nicht als Uhrzeit | Kein Verrutschen bei Mitternacht, Zeitumstellung oder Reisen |
| 6 | Unbekannte Nährwerte bleiben „unbekannt“ | Keine erfundenen Werte |
| 7 | Eigene Dateien im Web-Backup-Format | Umzug von der Web-App ist möglich, Trainings gehen nicht verloren |
| 8 | Keine iCloud-Synchronisierung | Apple verbietet persönliche Gesundheitsdaten in iCloud (Richtlinie 5.1.3) |
| 9 | KI wählt nur Lebensmittel und Mengen, die App rechnet | So kann die KI keine Nährwerte erfinden |
| 10 | Login wird freiwillig | Ohne Konto fallen weniger Daten an |
| 11 | Zuerst nur helles Design | Kleiner Umfang, passt zum gewünschten weißen Stil. Dunkel folgt später |
| 12 | Keine Fremdbibliotheken in der App | Weniger Risiko, weniger Wartung |

## Grenzen der Entwicklungsumgebung

| Grenze | Lösung |
|---|---|
| Der Cloud-Rechner ist kein Mac, Xcode läuft dort nicht | Rechenkern wird dort getestet, die App baut und testet ein Mac von GitHub |
| Der Simulator hat keine Kamera | Barcode-Scanner lässt sich erst auf einem echten iPhone endgültig prüfen |
| Ohne Apple Developer Program (99 $ pro Jahr) kein TestFlight, kein App Store, kein „Mit Apple anmelden“ | Zum Ausprobieren lässt sich die App über den PC mit einer kostenlosen Apple-ID installieren und muss alle 7 Tage erneuert werden |
