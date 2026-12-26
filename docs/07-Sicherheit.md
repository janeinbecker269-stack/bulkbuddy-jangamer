# 7. Sicherheitskonzept

Orientierung nach DSGVO und Apple-Richtlinien, keine Rechtsberatung.

## Welche Daten es gibt

Gewicht, Größe, Geburtsjahr und Ernährung können Gesundheitsdaten sein (DSGVO Art. 9). Deshalb gilt: so wenig wie möglich erheben, auf dem Gerät lassen, jederzeit exportieren und löschen können.

## Umgesetzt

| Regel | Umsetzung |
|---|---|
| Daten bleiben auf dem iPhone | Die App enthält keinen Netzwerkcode, keine Werbung, kein Tracking |
| Keine iCloud-Synchronisierung | In der Datenbank ausdrücklich abgeschaltet |
| Verschlüsselung | iOS verschlüsselt App-Daten, wenn ein Gerätecode gesetzt ist |
| Kein Protokoll | Die App schreibt keine persönlichen Daten in Protokolle |
| Fremde Dateien | Backups werden vollständig geprüft, bevor sie etwas ersetzen, und erst nach Bestätigung eingespielt |
| Export und Löschen | Beides im Profil, Löschen mit Rückfrage |
| Kein Schlüssel im Code | Es gibt derzeit keinen. Das Projekt ist öffentlich, also darf nie einer hinein |
| Minderjährige | Kein automatisches Kalorienziel unter 18 |

Ein iPhone-Backup über iCloud oder den PC kann die App-Daten enthalten. Das steuert die Person in den iOS-Einstellungen.

## Vorgaben für spätere Meilensteine

- **Login:** Passwörter verarbeitet nur Supabase. Anmeldedaten liegen im Schlüsselbund (Keychain). Server in der EU.
- **Datenbank:** Zugriffsregel auf jeder Tabelle und automatische Tests dagegen. Der Server-Schlüssel kommt nie in die App.
- **KI:** Der Schlüssel liegt nur auf dem Server. Vor der ersten Nutzung eine ausdrückliche Einwilligung. Gesendet werden nur nötige Zahlen, kein Name und keine E-Mail. Tageslimit gegen Missbrauch.
- **Barcode:** Kamerabilder bleiben auf dem Gerät. An Open Food Facts geht nur die Nummer.
- **Vor einer Veröffentlichung:** Datenschutzerklärung, Verträge zur Auftragsverarbeitung, Prüfung durch eine fachkundige Person.

## Immer nur mit Zustimmung

Veröffentlichen, Kostenpflichtiges aktivieren, Daten löschen oder produktive Daten ändern.
