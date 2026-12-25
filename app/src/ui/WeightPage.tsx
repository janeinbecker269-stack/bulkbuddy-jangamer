import { useMemo, useState } from 'react'
import { formatDay } from '../core/dates'
import { weeklyRate, withAverage } from '../core/weight'
import type { Weight } from '../core/types'
import { update, useAppState } from '../store'
import { NumberField } from './components'
import { kg, signed } from './format'
import { useToast } from './toast'
import { WeightChart } from './WeightChart'

export function WeightPage({ now }: { now: string }) {
  const { weights } = useAppState()
  const toast = useToast()
  const points = useMemo(() => withAverage(weights), [weights])
  const rate = useMemo(() => weeklyRate(weights), [weights])
  const last = points.at(-1)
  const [value, setValue] = useState<number | null>(last?.kg ?? null)
  const [date, setDate] = useState(now)
  const [all, setAll] = useState(false)
  const put = (w: Weight) => update((s) => ({ ...s, weights: [...s.weights.filter((o) => o.date !== w.date), w].sort((a, b) => a.date.localeCompare(b.date)) }))
  const newest = points.toReversed()

  return (
    <>
      <h1>Gewicht</h1>
      <section className="card">
        <form className="weigh" noValidate onSubmit={(e) => {
          e.preventDefault()
          if (value === null || !date || date > now) return
          put({ date, kg: Math.round(value * 10) / 10 })
          toast({ text: `${kg(value)} kg gespeichert` })
        }}>
          <NumberField label="Gewicht" unit="kg" value={value} onChange={setValue} min={35} max={250} />
          <div className="field">
            <label htmlFor="w-date">Tag</label>
            <input id="w-date" type="date" value={date} max={now} onChange={(e) => setDate(e.target.value)} />
          </div>
          <button className="primary" disabled={value === null || !date || date > now}>Speichern</button>
        </form>
      </section>

      {last && (
        <section className="card">
          <div className="stats">
            <div><span className="muted">7-Tage-Schnitt</span><strong>{kg(last.avg)} kg</strong></div>
            <div><span className="muted">Tempo pro Woche</span><strong>{rate === null ? '–' : `${signed(rate, 2)} kg`}</strong></div>
          </div>
          {points.length >= 2 ? <WeightChart points={points} /> : <p className="empty">Ab der zweiten Messung siehst du hier deinen Verlauf.</p>}
          <p className="muted">
            {rate === null
              ? 'Das Tempo erscheint nach 5 Messungen über mindestens 10 Tage. Am besten morgens nüchtern wiegen.'
              : `Beim Muskelaufbau gelten etwa ${signed(last.avg * 0.0025, 2)} bis ${signed(last.avg * 0.005, 2)} kg pro Woche als sinnvoll.`}
          </p>
        </section>
      )}

      {points.length > 0 && (
        <section className="card">
          <h2>Einträge</h2>
          <ul className="rows plain">
            {(all ? newest : newest.slice(0, 7)).map((w) => (
              <li key={w.date}>
                <span><b>{kg(w.kg)} kg</b><small>{formatDay(w.date, now)}{w.date.slice(0, 4) !== now.slice(0, 4) && ` ${w.date.slice(0, 4)}`}</small></span>
                <button className="link" aria-label={`Eintrag vom ${formatDay(w.date, now)} löschen`} onClick={() => {
                  update((s) => ({ ...s, weights: s.weights.filter((o) => o.date !== w.date) }))
                  toast({ text: 'Messung gelöscht', undo: () => put({ date: w.date, kg: w.kg }) })
                }}>Löschen</button>
              </li>
            ))}
          </ul>
          {points.length > 7 && <button className="ghost" onClick={() => setAll(!all)}>{all ? 'Weniger zeigen' : `Alle ${points.length} zeigen`}</button>}
        </section>
      )}
    </>
  )
}
