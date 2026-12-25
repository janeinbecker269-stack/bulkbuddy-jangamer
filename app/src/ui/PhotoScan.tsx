import { useEffect, useRef, useState } from 'react'
import { copyPrompt, parseEstimate, type Estimate } from '../core/estimate'
import type { Entry, Meal } from '../core/types'
import { shrink } from '../photo/image'
import { readKey } from '../photo/key'
import { EstimateReview } from './EstimateReview'
import { useToast } from './toast'

type Step = { kind: 'start' } | { kind: 'working'; url: string } | { kind: 'review'; estimate: Estimate; url?: string }

/** Essen fotografieren und schätzen lassen. Zwei Wege mit demselben Ergebnis:
 *  direkt (eigener API-Schlüssel) oder kostenlos über die Claude-App mit Kopieren und Einfügen. */
export function PhotoScan({ meal, onSave }: { meal: Meal; onSave: (items: Pick<Entry, 'name' | 'grams' | 'nutrients'>[], meal: Meal) => void }) {
  const [step, setStep] = useState<Step>({ kind: 'start' })
  const [note, setNote] = useState('')
  const [error, setError] = useState('')
  const [key] = useState(readKey)
  const request = useRef<AbortController | null>(null)
  useEffect(() => () => request.current?.abort(), [])

  const scan = async (file: File) => {
    setError('')
    const control = new AbortController()
    request.current = control
    try {
      const { url, base64 } = await shrink(file)
      if (control.signal.aborted) return
      setStep({ kind: 'working', url })
      const { estimatePhoto } = await import('../photo/claude')
      const estimate = await estimatePhoto(key!, base64, note, control.signal)
      if (!control.signal.aborted) setStep({ kind: 'review', estimate, url })
    } catch (e) {
      if (control.signal.aborted) return
      setError((e as Error).message)
      setStep({ kind: 'start' })
    }
  }

  if (step.kind === 'review') return <EstimateReview estimate={step.estimate} photo={step.url} meal={meal} onSave={onSave} onRetry={() => setStep({ kind: 'start' })} />

  if (step.kind === 'working') {
    return (
      <div className="stack">
        <img className="photo" src={step.url} alt="Dein Foto" />
        <p className="muted center" role="status">Essen wird geschätzt. Das dauert einen Moment …</p>
        <button className="ghost" onClick={() => { request.current?.abort(); setStep({ kind: 'start' }) }}>Abbrechen</button>
      </div>
    )
  }

  return (
    <div className="stack">
      {error && <p className="note" role="alert">{error}</p>}
      <div className="field">
        <label htmlFor="photo-note">Was sieht man nicht? <span className="muted">(optional)</span></label>
        <input id="photo-note" value={note} maxLength={300} autoComplete="off" placeholder="z. B. mit 1 EL Olivenöl gebraten" onChange={(e) => setNote(e.target.value)} />
      </div>
      {key ? (
        <>
          <PickPhoto label="Foto aufnehmen" primary capture onFile={scan} />
          <PickPhoto label="Aus Fotos wählen" onFile={scan} />
          <p className="muted">Fotografiere schräg von oben, mit dem ganzen Teller und Besteck im Bild. Das Foto geht zur Auswertung an Anthropic, den Anbieter von Claude.</p>
        </>
      ) : (
        <ViaClaudeApp note={note} onEstimate={(estimate) => setStep({ kind: 'review', estimate })} />
      )}
    </div>
  )
}

function PickPhoto({ label, primary, capture, onFile }: { label: string; primary?: boolean; capture?: boolean; onFile: (f: File) => void }) {
  return (
    <label className={`file-btn ${primary ? 'primary' : 'soft'}`}>
      {label}
      <input
        type="file"
        accept="image/*"
        capture={capture ? 'environment' : undefined}
        onChange={(e) => {
          const file = e.target.files?.[0]
          e.target.value = ''
          if (file) onFile(file)
        }}
      />
    </label>
  )
}

function ViaClaudeApp({ note, onEstimate }: { note: string; onEstimate: (e: Estimate) => void }) {
  const toast = useToast()
  const [answer, setAnswer] = useState('')
  const [copied, setCopied] = useState(false)
  const [manual, setManual] = useState(false)
  const [error, setError] = useState('')

  const read = (text: string) => {
    setAnswer(text)
    setError('')
    try {
      onEstimate(parseEstimate(text))
    } catch (e) {
      setError((e as Error).message)
    }
  }

  return (
    <ol className="steps">
      <li>
        <b>Auftrag kopieren</b>
        <button className={copied ? 'soft' : 'primary'} onClick={async () => {
          try {
            await navigator.clipboard.writeText(copyPrompt(note))
            setCopied(true)
            toast({ text: 'Kopiert' })
          } catch {
            setManual(true)
          }
        }}>{copied ? 'Kopiert ✓' : 'Auftrag kopieren'}</button>
        {manual && <textarea readOnly rows={4} aria-label="Auftrag zum Kopieren" value={copyPrompt(note)} onFocus={(e) => e.target.select()} />}
      </li>
      <li>
        <b>In Claude einfügen und Foto anhängen</b>
        <a className="soft" href="https://claude.ai/new" target="_blank" rel="noreferrer">Claude öffnen</a>
        <small className="muted">Dort das Essen fotografieren, abschicken und die Antwort kopieren.</small>
      </li>
      <li>
        <b>Antwort hier einfügen</b>
        <textarea rows={3} aria-label="Antwort von Claude" placeholder="Hier tippen und einfügen" value={answer} onChange={(e) => (e.target.value.includes('}') ? read(e.target.value) : setAnswer(e.target.value))} />
        {error && <p className="error" role="alert">{error}</p>}
        <button className="soft" disabled={!answer.trim()} onClick={() => read(answer)}>Schätzung ansehen</button>
      </li>
      <li className="tip-row"><small className="muted">Lieber ohne Umweg? Im Profil unter „Foto-Scanner“ kannst du die direkte Auswertung einrichten.</small></li>
    </ol>
  )
}
