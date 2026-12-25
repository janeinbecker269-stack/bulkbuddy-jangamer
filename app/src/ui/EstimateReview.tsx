import { useState } from 'react'
import type { Estimate } from '../core/estimate'
import { forGrams, sum } from '../core/nutrition'
import { MEALS, type Entry, type Meal } from '../core/types'
import { Chips, Icon, NumberField } from './components'
import { int, MEAL_NAME, summary } from './format'

/** Geschätzte Bestandteile prüfen, Mengen korrigieren, eintragen. */
export function EstimateReview({ estimate, photo, meal: startMeal, onSave, onRetry }: {
  estimate: Estimate
  photo?: string
  meal: Meal
  onSave: (items: Pick<Entry, 'name' | 'grams' | 'nutrients'>[], meal: Meal) => void
  onRetry: () => void
}) {
  const [items, setItems] = useState(() => estimate.items.map((x, id) => ({ ...x, id, grams: x.grams as number | null })))
  const [meal, setMeal] = useState(startMeal)
  const rows = items.map((x) => ({ ...x, nutrients: forGrams(x.per100, x.grams ?? 0) }))
  const total = sum(rows.map((x) => x.nutrients))
  const ready = items.length > 0 && items.every((x) => x.grams !== null)

  return (
    <div className="stack">
      {photo && <img className="photo small" src={photo} alt="Dein Foto" />}
      <section className="card estimate-total" aria-live="polite">
        <strong>≈ {int(total.kcal)} kcal</strong>
        <p className="muted">{int(total.p)} g Protein · {int(total.c)} g Kohlenhydrate · {int(total.f)} g Fett</p>
      </section>
      <p className="note">Das ist eine KI-Schätzung und kann deutlich danebenliegen, vor allem bei Öl und Soßen. Passe die Mengen an, wenn du es besser weißt.{estimate.hint && ` ${estimate.hint}`}</p>
      <ul className="card estimate">
        {rows.map((x) => (
          <li key={x.id}>
            <div><b>{x.name}</b><small>{summary(x.nutrients)}</small></div>
            <NumberField label={`Menge ${x.name}`} hideLabel unit="g" value={x.grams} min={1} max={5000} onChange={(grams) => setItems((all) => all.map((o) => (o.id === x.id ? { ...o, grams } : o)))} />
            <button className="icon-btn" aria-label={`${x.name} entfernen`} onClick={() => setItems((all) => all.filter((o) => o.id !== x.id))}><Icon name="close" size={18} /></button>
          </li>
        ))}
        {items.length === 0 && <li className="empty">Alles entfernt.</li>}
      </ul>
      <Chips label="Mahlzeit" value={meal} options={MEALS.map((m) => [m, MEAL_NAME[m]] as const)} onChange={setMeal} />
      <button className="primary" disabled={!ready} onClick={() => onSave(rows.map(({ name, grams, nutrients }) => ({ name, grams: grams!, nutrients })), meal)}>Eintragen</button>
      <button className="ghost" onClick={onRetry}>Noch mal schätzen</button>
    </div>
  )
}
