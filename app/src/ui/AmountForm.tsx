import { useState } from 'react'
import { forGrams } from '../core/nutrition'
import { MEALS, type Meal, type Nutrients } from '../core/types'
import { foodById } from '../data/foods'
import { Chips, NumberField } from './components'
import { gramsOf, int, MEAL_NAME } from './format'

/** Menge und Mahlzeit wählen, Nährwerte rechnen live mit. */
export function AmountForm({ name, foodId, per100, grams: start, meal: startMeal, submit, onSubmit }: {
  name: string
  foodId: string
  per100: Nutrients
  grams: number
  meal: Meal
  submit: string
  onSubmit: (r: { grams: number; meal: Meal; nutrients: Nutrients }) => void
}) {
  const [grams, setGrams] = useState<number | null>(start)
  const [meal, setMeal] = useState(startMeal)
  const food = foodById.get(foodId)
  const n = forGrams(per100, grams ?? 0)
  return (
    <form className="stack" noValidate onSubmit={(e) => { e.preventDefault(); if (grams) onSubmit({ grams, meal, nutrients: n }) }}>
      <div>
        <h3 className="food-title">{name}</h3>
        {food?.detail && food.detail !== name && <p className="muted">{food.detail}</p>}
      </div>
      <NumberField label="Menge" unit="g" value={grams} onChange={setGrams} min={1} max={5000} />
      {food?.portions && food.portions.length > 0 && (
        <div className="chips" role="group" aria-label="Portionen, ungefähre Gewichte">
          {food.portions.map((p) => (
            <button key={p.label} type="button" aria-pressed={grams === p.grams} onClick={() => setGrams(p.grams)}>{p.label} ≈ {p.grams} g</button>
          ))}
        </div>
      )}
      <dl className="facts" aria-live="polite">
        <div className="big"><dt>Kalorien</dt><dd>{int(n.kcal)} kcal</dd></div>
        <div><dt>Protein</dt><dd>{gramsOf(n.p)}</dd></div>
        <div><dt>Kohlenhydrate</dt><dd>{gramsOf(n.c)}</dd></div>
        <div><dt>Fett</dt><dd>{gramsOf(n.f)}</dd></div>
      </dl>
      <Chips label="Mahlzeit" value={meal} options={MEALS.map((m) => [m, MEAL_NAME[m]] as const)} onChange={setMeal} />
      <button className="primary" disabled={!grams}>{submit}</button>
    </form>
  )
}
