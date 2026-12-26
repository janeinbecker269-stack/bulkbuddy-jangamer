# 5. Entwicklungs-Roadmap

| Meilenstein | Inhalt | Fertig, wenn |
|---|---|---|
| **1. Grundgerüst** | Ziele, Tagebuch mit vier Mahlzeiten, Suche, eigene Lebensmittel, „Was fehlt mir noch?“, Gewicht mit Diagramm, Profil, Backup | App baut, alle Tests laufen im Simulator |
| **2. Schneller eintragen** | Barcode-Scanner, eigene Mahlzeiten speichern und Mahlzeit vom Vortag übernehmen (beides schon fertig) | Tests grün, Scanner auf echtem iPhone geprüft |
| **3. Fortschritt und Training** | Diagramme für Kalorien und Protein, persönliche Empfehlungen aus dem Gewichtsverlauf, Trainingsmodul (vorgezogen, siehe [Plan](08-Training.md)) | Empfehlungen sind mit Rechentests belegt |
| **4. Konto (freiwillig)** | Registrierung, Login, Abgleich, Konto löschen | Zugriffstests bestanden. Braucht ein Supabase-Konto |
| **5. KI-Coach** | Fragen zur Ernährung, Vorschläge aus dem Katalog | Einwilligung, Tageslimit und Kosten pro Nutzer gemessen |
| **6. Veröffentlichung** | Neuer Name, Datenschutzerklärung, dunkles Design, TestFlight | Nur nach Zustimmung. Braucht das Apple Developer Program |

**Warum der Login nicht zuerst kommt:** Er macht die App für den Eigengebrauch nicht besser, braucht aber ein fremdes Konto und bringt persönliche Daten ins Internet. Die Datenbank ist so gebaut, dass er später dazukommen kann.
