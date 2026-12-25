import { useState } from 'react'
import { looksLikeKey, readKey, writeKey } from '../photo/key'
import { Sheet } from './components'
import { useToast } from './toast'

export function PhotoSetup({ onClose }: { onClose: () => void }) {
  const toast = useToast()
  const [saved, setSaved] = useState(readKey)
  const [text, setText] = useState('')
  const key = text.trim()
  return (
    <Sheet title="Foto-Scanner" onClose={onClose}>
      {saved ? (
        <>
          <p>Die direkte Auswertung ist an. Dein Schlüssel endet auf <b>{saved.slice(-4)}</b>.</p>
          <p className="muted">Er liegt nur auf diesem Gerät und ist nicht im Backup enthalten.</p>
          <button className="danger" onClick={() => { writeKey(null); setSaved(null); toast({ text: 'Schlüssel entfernt' }) }}>Schlüssel entfernen</button>
        </>
      ) : (
        <>
          <p><b>Kostenlos:</b> Du brauchst nichts einzurichten. Beim Eintragen führt dich „Foto“ über die Claude-App.</p>
          <p><b>Direkt in BulkBuddy:</b> schneller, kostet aber pro Foto grob geschätzt ein paar Cent. Dafür brauchst du einen eigenen API-Schlüssel. Ein Claude-Abo reicht dafür nicht.</p>
          <ol className="prose list">
            <li>Melde dich in der <a href="https://platform.claude.com" target="_blank" rel="noreferrer">Claude Console</a> an und lade ein kleines Guthaben auf.</li>
            <li>Lege dort unter „API Keys“ einen neuen Schlüssel an, nur für BulkBuddy.</li>
            <li>Kopiere ihn hier hinein.</li>
          </ol>
          <form className="stack" onSubmit={(e) => {
            e.preventDefault()
            if (!looksLikeKey(key)) return
            if (!writeKey(key)) return toast({ text: 'Konnte nicht gespeichert werden' })
            setSaved(key)
            setText('')
          }}>
            <div className="field">
              <label htmlFor="api-key">API-Schlüssel</label>
              <input id="api-key" type="password" autoComplete="off" value={text} placeholder="sk-ant-…" onChange={(e) => setText(e.target.value)} />
              {key.length > 6 && !looksLikeKey(key) && <p className="error">Der Schlüssel beginnt mit „sk-ant-“ und ist deutlich länger.</p>}
            </div>
            <button className="primary" disabled={!looksLikeKey(key)}>Speichern</button>
          </form>
          <p className="muted">Der Schlüssel ist wie ein Passwort: Schick ihn niemandem, auch nicht im Chat. Lade nur wenig Guthaben auf, dann ist das Risiko klein.</p>
        </>
      )}
    </Sheet>
  )
}
