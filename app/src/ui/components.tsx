import { useEffect, useId, useRef, useState, type ReactNode } from 'react'
import { parseNumber } from './format'

const paths = {
  today: 'M4 11.5 12 5l8 6.5V19a1 1 0 0 1-1 1h-4v-5H9v5H5a1 1 0 0 1-1-1z',
  idea: 'M9 18h6m-5 3h4M12 3a6 6 0 0 0-3.8 10.6c.5.5.8 1.1.8 1.9h6c0-.8.3-1.4.8-1.9A6 6 0 0 0 12 3',
  weight: 'M4 17l5-5 4 3 7-8m0 0h-5m5 0v5',
  profile: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8m-7 8a7 7 0 0 1 14 0',
  plus: 'M12 5v14M5 12h14',
  close: 'M6 6l12 12M18 6 6 18',
  back: 'M15 5l-7 7 7 7',
  next: 'M9 5l7 7-7 7',
  barcode: 'M4 6v12M7.5 6v12M11 6v12M13.5 6v12M17 6v12M20 6v12',
  training: 'M4 9v6m3-8v10m10-10v10m3-8v6M7 12h10',
  camera: 'M4 8h3l1.5-2h7L17 8h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1m8 9a4 4 0 1 0 0-8 4 4 0 0 0 0 8',
  check: 'M5 12.5l4.5 4.5L19 7.5',
  repeat: 'M4 12a8 8 0 0 1 14-5.3L20 9m0-5v5h-5M20 12a8 8 0 0 1-14 5.3L4 15m0 5v-5h5',
  search: 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14m5-2 4 4',
}

export function Icon({ name, size = 24 }: { name: keyof typeof paths; size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d={paths[name]} />
    </svg>
  )
}

/** Vollbild-Dialog. Nutzt das eingebaute <dialog>: Fokus und Escape-Taste funktionieren von selbst. */
export function Sheet({ title, onClose, onBack, children }: { title: string; onClose: () => void; onBack?: () => void; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null)
  const id = useId()
  useEffect(() => {
    const d = ref.current!
    if (!d.open) d.showModal()
    return () => d.close()
  }, [])
  return (
    <dialog
      ref={ref}
      className="sheet"
      aria-labelledby={id}
      onCancel={(e) => {
        if (e.target !== ref.current) return
        e.preventDefault()
        ;(onBack ?? onClose)()
      }}
    >
      <header className="sheet-head">
        {onBack ? (
          <button className="icon-btn" onClick={onBack} aria-label="Zurück"><Icon name="back" /></button>
        ) : (
          <span className="icon-gap" />
        )}
        <h2 id={id}>{title}</h2>
        <button className="icon-btn" onClick={onClose} aria-label="Schließen"><Icon name="close" /></button>
      </header>
      <div className="sheet-body">{children}</div>
    </dialog>
  )
}

export function Meter({ label, value, goal }: { label: string; value: number; goal: number }) {
  const share = goal > 0 ? Math.min(1, value / goal) : 0
  return (
    <div className="meter">
      <div className="meter-top">
        <span>{label}</span>
        <span className="muted"><b>{Math.round(value)}</b> / {Math.round(goal)} g</span>
      </div>
      <div className="track" role="progressbar" aria-label={label} aria-valuemin={0} aria-valuemax={Math.round(goal)} aria-valuenow={Math.min(Math.round(value), Math.round(goal))} aria-valuetext={`${Math.round(value)} von ${Math.round(goal)} Gramm`}>
        <span style={{ width: `${share * 100}%` }} />
      </div>
    </div>
  )
}

export function Ring({ share, children }: { share: number; children: ReactNode }) {
  const r = 86
  const len = 2 * Math.PI * r
  const s = Math.max(0, Math.min(1, share))
  return (
    <div className="ring">
      <svg viewBox="0 0 200 200" aria-hidden="true">
        <circle cx="100" cy="100" r={r} className="ring-track" />
        {s > 0 && <circle cx="100" cy="100" r={r} className="ring-fill" strokeDasharray={`${s * len} ${len}`} transform="rotate(-90 100 100)" />}
      </svg>
      <div className="ring-text">{children}</div>
    </div>
  )
}

interface NumberFieldProps {
  label: string
  unit?: string
  value: number | null
  onChange: (n: number | null) => void
  min: number
  max: number
  optional?: boolean
  autoFocus?: boolean
  hideLabel?: boolean
}

/** Zahleneingabe mit deutschem Komma. Meldet null, solange die Eingabe leer oder ungültig ist. */
export function NumberField({ label, unit, value, onChange, min, max, optional, autoFocus, hideLabel }: NumberFieldProps) {
  const [text, setText] = useState(value === null ? '' : String(value).replace('.', ','))
  const [touched, setTouched] = useState(false)
  const id = useId()
  const parsed = parseNumber(text)
  // Änderungen von außen übernehmen (z. B. Portions-Knopf), ohne das Tippen zu stören.
  useEffect(() => {
    if (value !== null && value !== parseNumber(text)) setText(String(value).replace('.', ','))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value])
  const empty = text.trim() === ''
  const bad = empty ? !optional : parsed === null || parsed < min || parsed > max
  const message = empty ? 'Bitte ausfüllen.' : `Bitte eine Zahl von ${min} bis ${max} eingeben.`
  return (
    <div className="field">
      <label htmlFor={id} className={hideLabel ? 'sr-only' : undefined}>{label}{optional && <span className="muted"> (optional)</span>}</label>
      <div className="input-row">
        <input
          id={id}
          inputMode="decimal"
          autoComplete="off"
          autoFocus={autoFocus}
          value={text}
          aria-invalid={touched && bad}
          aria-describedby={touched && bad ? `${id}-e` : undefined}
          onFocus={(e) => e.target.select()}
          onBlur={() => setTouched(true)}
          onChange={(e) => {
            setText(e.target.value)
            const n = parseNumber(e.target.value)
            onChange(n !== null && n >= min && n <= max ? n : null)
          }}
        />
        {unit && <span className="unit">{unit}</span>}
      </div>
      {touched && bad && <p className="error" id={`${id}-e`}>{message}</p>}
    </div>
  )
}

export function Choice<T extends string>({ label, value, options, onChange }: {
  label: string
  value: T
  options: { value: T; title: string; text?: string }[]
  onChange: (v: T) => void
}) {
  const name = useId()
  return (
    <fieldset className="choice">
      <legend>{label}</legend>
      {options.map((o) => (
        <label key={o.value} className={o.value === value ? 'on' : ''}>
          <input type="radio" name={name} checked={o.value === value} onChange={() => onChange(o.value)} />
          <span><b>{o.title}</b>{o.text && <small>{o.text}</small>}</span>
        </label>
      ))}
    </fieldset>
  )
}

export function Chips<T extends string>({ label, value, options, onChange, scroll }: {
  label: string
  value: T
  options: readonly (readonly [T, string])[]
  onChange: (v: T) => void
  /** Eine Zeile zum Wischen statt Umbruch, für viele Einträge. */
  scroll?: boolean
}) {
  return (
    <div className={scroll ? 'chips scroll' : 'chips'} role="group" aria-label={label}>
      {options.map(([v, text]) => (
        <button key={v} type="button" aria-pressed={v === value} onClick={() => onChange(v)}>{text}</button>
      ))}
    </div>
  )
}
