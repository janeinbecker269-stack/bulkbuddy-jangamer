# BulkBuddy

Web-App für den Muskelaufbau: Kalorien und Protein tracken und sehen, was heute noch fehlt.
Läuft im Browser, lässt sich auf den Home-Bildschirm legen und funktioniert dann auch offline.
Alle Eingaben bleiben auf dem Gerät.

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
| `app/src/core` | Rechenlogik ohne Oberfläche: Ziele, Suche, Vorschläge, Gewicht, Backup-Prüfung |
| `app/src/data` | Lebensmittelkatalog, Alltagsnamen mit Portionen, Mahlzeitideen |
| `app/src/ui` | Alle Bildschirme |
| `app/src/store.ts` | Speichern auf dem Gerät |
| `app/tests` | Automatische Tests |

## Entwickeln

Benötigt [Node.js](https://nodejs.org) 22 oder neuer.

```
cd app
npm install
npm run dev      # App lokal starten
npm test         # Rechentests
npm run build    # Fertige App nach app/dist
```

`npm run build:single` erzeugt die App als einzelne HTML-Datei zum Ausprobieren.

## Datenquellen

- Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS), Version 4.0 — Deutsche Nährstoffdatenbank. Karlsruhe.
  [DOI 10.25826/Data20251217-134202-0](https://doi.org/10.25826/Data20251217-134202-0), Lizenz [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.de).
  Änderungen: auf vier Nährwerte gekürzt, gerundet, Spuren als 0 gewertet, häufige Lebensmittel umbenannt.
- Barcode-Produkte: [Open Food Facts](https://world.openfoodfacts.org), Lizenz [ODbL](https://opendatacommons.org/licenses/odbl/1-0/).
