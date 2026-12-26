# 4. Benötigte Schnittstellen

| Schnittstelle | Wofür | Zugang | Kosten | Stand |
|---|---|---|---|---|
| BLS 4.0 (Max Rubner-Institut) | Nährwerte von 7.140 Lebensmitteln | Datei in der App, CC BY 4.0 | 0 € | Umgesetzt |
| Backup-Datei (JSON, Version 1) | Umzug zwischen Web-App und iPhone | Lokal | 0 € | Umgesetzt |
| Open Food Facts | Markenprodukte per Barcode | Ohne Schlüssel, 15 Abfragen pro Minute, ODbL | 0 € | Meilenstein 2 |
| VisionKit (Apple) | Barcode mit der Kamera lesen | Im System, fragt nach Kamera | 0 € | Meilenstein 2 |
| Supabase Auth | Registrierung und Login per E-Mail | Konto nötig | 0 € im Gratis-Tarif | Meilenstein 4 |
| Supabase Datenbank | Abgleich zwischen Geräten | Konto nötig | 0 € im Gratis-Tarif | Meilenstein 4 |
| Supabase Edge Function | Hält den KI-Schlüssel geheim, setzt Tageslimit | Konto nötig | 0 € im Gratis-Tarif | Meilenstein 5 |
| Claude API | KI-Ernährungscoach | API-Schlüssel, nur auf dem Server | Pro Anfrage | Meilenstein 5 |
| Mit Apple anmelden | Login ohne Passwort | Apple Developer Program | 99 $ pro Jahr | Offen |

Regeln:
- Open Food Facts wird nur beim Scannen gefragt, nie beim Tippen, und nie mit dem BLS-Katalog vermischt.
- Kostenpflichtiges wird nur nach ausdrücklicher Zustimmung eingerichtet.
