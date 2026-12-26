# 3. Datenbankkonzept

## Auf dem iPhone (umgesetzt)

SwiftData, Schema-Version 1. Tage sind fortlaufende Nummern (0 = 1.1.1970).

| Tabelle | Inhalt | Regeln |
|---|---|---|
| `ProfileRecord` | Geschlecht für die Formel, Geburtsjahr, Größe, Aktivität, Ziel | Ein Datensatz |
| `GoalRecord` | gültig ab, kcal, Protein, Fett, Kohlenhydrate | Eins pro Tag. Alte Tage behalten ihr Ziel |
| `EntryRecord` | Tag, Mahlzeit, Lebensmittel, Gramm, Nährwerte, geschätzt ja/nein, Zeitpunkt | Nährwerte der gegessenen Menge, Index auf Tag |
| `OwnFoodRecord` | Name, Werte pro 100 g, Barcode, Herkunft | Löschen ändert das Tagebuch nicht |
| `WeightRecord` | Tag, kg | Ein Wert pro Tag |
| `WorkoutRecord`, `OwnExerciseRecord` | Trainings aus der Web-App | Werden gespeichert, Anzeige folgt |
| `SavedMealRecord` | Name, Zutaten mit Gramm und Nährwerten | Behält die Werte vom Speichern |
| `MetaRecord` | Tag des letzten Backups | Ein Datensatz |

Der Lebensmittelkatalog (7.140 Einträge, BLS 4.0) ist eine mitgelieferte Datei und keine Tabelle. Updates daran berühren keine Nutzerdaten.

**Änderungen am Schema:** Jede Änderung nach der ersten Installation auf einem echten iPhone bekommt eine neue Schema-Version und einen Migrationsschritt in `Services/Storage.swift`. Lässt sich die Datenbank nicht öffnen, zeigt die App eine Meldung und löscht nichts.

## Auf dem Server (geplant, noch nicht umgesetzt)

Postgres bei Supabase, erst mit dem Login. Dieselben Tabellen, zusätzlich:

| Feld | Zweck |
|---|---|
| `user_id` | Besitzer der Zeile |
| `updated_at` | Bei Konflikten gewinnt die neuere Änderung |
| `deleted_at` | Gelöschtes wird auch auf anderen Geräten gelöscht |

- Row Level Security auf jeder Tabelle: Lesen und Schreiben nur, wenn `user_id = auth.uid()`.
- Konto löschen entfernt alle Zeilen (`on delete cascade`).
- Automatische Tests prüfen, dass Person A keine Daten von Person B sieht.
