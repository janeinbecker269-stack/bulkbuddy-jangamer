import { useMemo, useState } from 'react'
import { goalFor, sum } from '../core/nutrition'
import { planRest, suggest, type Suggestion, type Tag } from '../core/suggest'
import { MEALS, type Entry, type Meal } from '../core/types'
import { foodById } from '../data/foods'
import { ideas } from '../data/ideas'
import { newId, update, useAppState } from '../store'
import { Chips, Sheet } from './components'
import { int, MEAL_NAME, mealForNow } from './format'
import { useToast } from './toast'

const FILTERS: readonly (readonly [Tag | 'all', string])[] = [
  ['all', 'Alles'], ['shake', 'Shake'], ['cold', 'Ohne Kochen'], ['warm', 'Warm'], ['vegetarian', 'Vegetarisch'], ['vegan', 'Vegan'],
]

export function SuggestSheet({ now, onClose }: { now: string; onClose: () => void }) {
  const state = useAppState()
  const toast = useToast()
  const [filter, setFilter] = useState<Tag | 'all'>('all')
  const [meal, setMeal] = useState<Meal>(() => mealForNow())
  const goal = goalFor(state.goals, now)!
  const eaten = sum(state.entries.filter((e) => e.date === now).map((e) => e.nutrients))
  const plan = planRest(goal, eaten)
  const kcal = plan.kind === 'open' ? plan.target.kcal : 0
  const p = plan.kind === 'open' ? plan.target.p : 0
  const list = useMemo(() => (kcal > 0 ? suggest(ideas, foodById, { kcal, p }, filter === 'all' ? null : filter) : []), [kcal, p, filter])

  const add = (s: Suggestion) => {
    const entries: Entry[] = s.items.map((i) => ({ id: newId(), date: now, meal, foodId: i.food.id, name: i.food.name, grams: i.grams, nutrients: i.nutrients }))
    const ids = new Set(entries.map((e) => e.id))
    update((st) => ({ ...st, entries: [...st.entries, ...entries] }))
    toast({ text: `${s.idea.name} eingetragen`, undo: () => update((st) => ({ ...st, entries: st.entries.filter((e) => !ids.has(e.id)) })) })
    onClose()
  }

  if (plan.kind === 'done') {
    return (
      <Sheet title="Was fehlt mir noch?" onClose={onClose}>
        <section className="card empty"><h2>Nichts mehr, Ziel erreicht</h2><p>Du hast heute {int(eaten.kcal)} kcal und {int(eaten.p)} g Protein gegessen.</p></section>
      </Sheet>
    )
  }

  const restP = Math.max(0, goal.p - eaten.p)
  return (
    <Sheet title="Was fehlt mir noch?" onClose={onClose}>
      <section className="card rest">
        {plan.proteinOnly ? (
          <p>Deine Kalorien sind fast voll, aber dir fehlen noch <b>{int(restP)} g Protein</b>. Hier sind magere Ideen.</p>
        ) : (
          <>
            <p>Heute fehlen dir noch <b>{int(goal.kcal - eaten.kcal)} kcal</b> und <b>{int(restP)} g Protein</b>.</p>
            {plan.meals > 1 && <p className="muted">Am besten auf {plan.meals} Mahlzeiten verteilt, also je etwa {int(kcal)} kcal und {int(p)} g Protein.</p>}
          </>
        )}
      </section>
      <Chips label="Filter" value={filter} options={FILTERS} onChange={setFilter} />
      {list.length === 0 && <p className="empty">Mit diesem Filter passt gerade nichts zu deinem Rest. Probier einen anderen.</p>}
      {list.length > 0 && (
        <div className="field inline">
          <label htmlFor="meal">Eintragen bei</label>
          <select id="meal" value={meal} onChange={(e) => setMeal(e.target.value as Meal)}>
            {MEALS.map((m) => <option key={m} value={m}>{MEAL_NAME[m]}</option>)}
          </select>
        </div>
      )}
      {list.map((s) => (
        <article key={s.idea.id} className="card idea">
          <header>
            <h2>{s.idea.name}</h2>
            <p className="muted">{int(s.total.kcal)} kcal · {int(s.total.p)} g Protein</p>
          </header>
          <ul>
            {s.items.map((i) => <li key={i.food.id}><span>{i.food.name}</span><span className="num">{int(i.grams)} g</span></li>)}
          </ul>
          <p className="muted">{s.idea.hint}</p>
          <button className="soft" aria-label={`${s.idea.name} eintragen`} onClick={() => add(s)}>Eintragen</button>
        </article>
      ))}
    </Sheet>
  )
}
