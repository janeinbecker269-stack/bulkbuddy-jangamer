# 8. Trainingsmodul: Plan und Regeln

## Einbau in die vorhandene App

| Schicht | Was dazukommt |
|---|---|
| `BulkBuddyCore` | `Training.swift` (Datentypen, Katalog, Suche), `TrainingLog.swift` (Verlauf, Rekorde, Vergleich, Steigerung, Statistik), `exercises.json` mit Beschreibungen, `plans.json` mit Vorlagen |
| `Models` | Tabellen für Trainings, Übungen, Sätze und Pläne. Die alte Zwischenlösung (Training als JSON-Block) entfällt |
| `Services` | Backup und Umzug aus der Web-App laufen über dieselbe Datei wie bisher |
| `Features/Training` | Startseite, laufendes Training, Pläne, Übungen, Verlauf |
| `Features/Progress` | Umschalter „Körper“ und „Training“ mit Diagrammen |
| `Features/Today` | Training des Tages neben Kalorien und Makros |

## Datenbank

```
PlanRecord ──< PlanExerciseRecord          Plan: Übung, Sätze, Wiederholungsbereich
WorkoutRecord ──< WorkoutExerciseRecord ──< SetRecord
   Tag, Start, Ende      Name, Art             kg, Wdh., RIR, erledigt
OwnExerciseRecord                          Eigene Übungen
```

- Löschen eines Trainings löscht seine Sätze mit. Pläne und vergangene Trainings hängen nicht voneinander ab.
- Rekorde, Volumen und Statistik werden immer aus den gespeicherten Sätzen berechnet und nirgends doppelt gespeichert.
- Jede Eingabe wird sofort gespeichert. Ein laufendes Training übersteht das Schließen der App.

## Rechenregeln

| Thema | Regel |
|---|---|
| Volumen | kg × Wiederholungen aller abgehakten Sätze, nur Übungen mit Gewicht. Es zählt das eingetragene Gewicht, bei Kurzhanteln also das einer Hantel |
| Bester Satz | Höchstes Gewicht, bei Gleichstand mehr Wiederholungen |
| Geschätztes Maximum (1RM) | Epley: kg × (1 + Wdh. ÷ 30), nur bis 12 Wiederholungen, immer als Schätzwert gekennzeichnet |
| Rekord | Mehr Gewicht als je zuvor, oder mehr Wiederholungen als je zuvor mit mindestens diesem Gewicht. Das erste Training einer Übung ist die Ausgangsbasis und kein Rekord |
| Vergleich | Mit dem letzten Training derselben Übung |
| Steigerung | Schaffen alle Sätze mit dem Höchstgewicht die obere Grenze des Bereichs (Standard 8 bis 12) und war kein Satz bei RIR 0, kommt mehr Gewicht als Vorschlag: 2 kg bei Kurzhanteln, 5 kg bei schweren Beinübungen, sonst 2,5 kg. Sonst eine Wiederholung mehr. Zweimal hintereinander unter der unteren Grenze: etwas weniger Gewicht |
| Übernahme | Es stehen immer die Werte vom letzten Mal im Training. Ein Vorschlag gilt erst nach dem Tippen auf „Übernehmen“ |
| Woche | Montag bis Sonntag |

Die Steigerungsregel ist die übliche doppelte Progression. Sie ist eine Orientierung und ersetzt keinen Trainer.

## Verbindung mit der Ernährung

- „Heute“ zeigt das Training des Tages unter den Mahlzeiten, „Training“ zeigt Kalorien und Makros von heute.
- „Fortschritt“ stellt Volumen und Körpergewicht untereinander auf derselben Zeitachse dar, mit getrennten Skalen.
- Das Kalorienziel ändert sich an Trainingstagen nicht. Das Training steckt schon im Aktivitätsfaktor und würde sonst doppelt zählen.

## Umsetzungsschritte

1. Katalog, Vorlagen und Rechenlogik mit Tests
2. Datenbank und Backup mit Tests
3. Bildschirme für Training, Pläne, Übungen und Verlauf
4. Diagramme und Verbindung mit der Ernährung
5. Automatischer Durchlauf im Simulator, Bildschirmfotos ansehen, Fehler beheben

Der Stand steht in [DEVELOPMENT_STATUS.md](../DEVELOPMENT_STATUS.md).
