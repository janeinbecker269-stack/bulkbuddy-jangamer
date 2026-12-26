# BulkBuddy

Web-App für den Muskelaufbau: Kalorien und Protein tracken, sehen, was heute noch fehlt, und Training mitschreiben.
Läuft im Browser, lässt sich auf den Home-Bildschirm legen und funktioniert dann auch offline.
Alle Eingaben bleiben auf dem Gerät. Nur Barcode-Nummern (Open Food Facts) und, falls eingerichtet, Fotos zur Schätzung (Anthropic) gehen nach außen.

**App öffnen:** https://janeinbecker269-stack.github.io/bulkbuddy-jangamer/

## Auf das iPhone bringen

1. Adresse der App in **Safari** öffnen.
2. Auf **Teilen** tippen, dann **Zum Home-Bildschirm**.
3. Die App ab jetzt nur noch über dieses Symbol öffnen. Safari und das Symbol haben getrennte Daten.
4. Ab und zu unter *Profil* ein Backup sichern.

Android: in Chrome öffnen, Menü, **App installieren**.

## Aufbau

| Ordner | Inhalt |
|---|---|
| `app/src/core` | Rechenlogik ohne Oberfläche: Ziele, Suche, Vorschläge, Training, Foto-Schätzung, Gewicht, Backup-Prüfung |
| `app/src/photo` | Foto verkleinern und direkt von Claude schätzen lassen |
| `app/src/data` | Lebensmittelkatalog, Alltagsnamen mit Portionen, Mahlzeitideen, Übungskatalog |
| `app/src/ui` | Alle Bildschirme |
| `app/src/store.ts` | Speichern auf dem Gerät |
| `app/tests` | Automatische Tests |

## iPhone-App (in Entwicklung)

Die native App entsteht im Ordner `ios` auf dem Zweig `ios-app` und ist noch nicht veröffentlicht.
Stand: [DEVELOPMENT_STATUS.md](DEVELOPMENT_STATUS.md) · Planung: [docs](docs/01-Architektur.md)

## Entwickeln

Benötigt [Node.js](https://nodejs.org) 22 oder neuer.

```
cd app
npm install
npm run dev      # App lokal starten
npm test         # Rechentests
npm run build    # Fertige App nach app/dist
```

`npm run test:browser` spielt die fertige App im Handyformat durch (braucht Playwright mit Chromium).
`npm run build:single` erzeugt die App als einzelne HTML-Datei zum Ausprobieren.

## Foto-Schätzung

- **Kostenlos:** Die App erstellt einen Auftrag zum Kopieren, Claude schätzt das Foto, die Antwort wird eingefügt.
- **Direkt:** mit eigenem API-Schlüssel (kostenpflichtig). Er liegt nur im Browser des Geräts, nie im Code und nie im Backup.

## Datenquellen

- Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS), Version 4.0 — Deutsche Nährstoffdatenbank. Karlsruhe.
  [DOI 10.25826/Data20251217-134202-0](https://doi.org/10.25826/Data20251217-134202-0), Lizenz [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.de).
  Änderungen: auf vier Nährwerte gekürzt, gerundet, Spuren als 0 gewertet, häufige Lebensmittel umbenannt.
- Barcode-Produkte: [Open Food Facts](https://world.openfoodfacts.org), Lizenz [ODbL](https://opendatacommons.org/licenses/odbl/1-0/).
