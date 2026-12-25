import { Sheet } from './components'

export function Sources({ onClose }: { onClose: () => void }) {
  return (
    <Sheet title="Quellen und Datenschutz" onClose={onClose}>
      <div className="prose">
        <h3>Datenschutz</h3>
        <p>Alles, was du einträgst, bleibt auf diesem Gerät. Es gibt kein Konto, keine Werbung und keine Auswertung. Nur beim Barcode-Nachschlagen wird die Barcode-Nummer an Open Food Facts gesendet, das dabei wie jede Webseite auch deine IP-Adresse sieht.</p>
        <p>Nutzt du die direkte Foto-Auswertung, geht das verkleinerte Foto ohne Aufnahmeort zusammen mit deiner Zusatzangabe an Anthropic (USA). BulkBuddy selbst speichert das Foto nicht. Schickst du es über die Claude-App, gelten die Einstellungen deines Claude-Kontos.</p>
        <h3>Nährwerte</h3>
        <p>Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS), Version 4.0. Karlsruhe. <a href="https://doi.org/10.25826/Data20251217-134202-0" target="_blank" rel="noreferrer">DOI 10.25826/Data20251217-134202-0</a>, Lizenz <a href="https://creativecommons.org/licenses/by/4.0/deed.de" target="_blank" rel="noreferrer">CC BY 4.0</a>. Änderungen: auf vier Nährwerte gekürzt, gerundet, Spuren als 0 gewertet, häufige Lebensmittel umbenannt.</p>
        <p>Produkte per Barcode: <a href="https://world.openfoodfacts.org" target="_blank" rel="noreferrer">Open Food Facts</a>, Lizenz <a href="https://opendatacommons.org/licenses/odbl/1-0/" target="_blank" rel="noreferrer">ODbL</a>.</p>
        <p>Portionsgewichte wie „1 Scheibe“ sind eigene, gerundete Richtwerte. Wiegen ist genauer.</p>
        <p>Foto-Schätzungen stammen von einer KI und sind im Tagebuch mit „geschätzt“ markiert. Sie sind ungenauer als Wiegen.</p>
        <h3>Kalorienziel</h3>
        <p>Grundumsatz nach Mifflin-St Jeor mal Aktivitätsfaktor, plus 10 oder 15 % zum Zunehmen. Protein: 1,8 g pro kg Körpergewicht, Fett: 0,9 g pro kg, der Rest sind Kohlenhydrate. Das sind Schätzwerte für gesunde Erwachsene und kein ärztlicher Rat.</p>
      </div>
    </Sheet>
  )
}
