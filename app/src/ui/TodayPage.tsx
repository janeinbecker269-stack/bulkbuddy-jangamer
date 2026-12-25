import { useState } from 'react'
import { addDays, formatDay } from '../core/dates'
import { goalFor, sum } from '../core/nutrition'
import { MEALS, type Entry, type Meal } from '../core/types'
import { update, useAppState } from '../store'
import { AddFood } from './AddFood'
import { Icon, Meter, Ring, Sheet } from './components'
import { AmountForm } from './AmountForm'
import { int, MEAL_NAME, summary } from './format'
import { useToast } from './toast'

export function TodayPage({ now, day, onDay, onIdeas }: { now: string; day: string; onDay: (d: string) => void; onIdeas: () => void }) {
  const state = useAppState()
  const toast = useToast()
  const [adding, setAdding] = useState<Meal | null>(null)
  const [editing, setEditing] = useState<Entry | null>(null)

  const goal = goalFor(state.goals, day)!
  const entries = state.entries.filter((e) => e.date === day)
  const eaten = sum(entries.map((e) => e.nutrients))
  const left = goal.kcal - eaten.kcal

  const remove = (entry: Entry) => {
    update((s) => ({ ...s, entries: s.entries.filter((e) => e.id !== entry.id) }))
    setEditing(null)
    toast({ text: `${entry.name} gelöscht`, undo: () => update((s) => ({ ...s, entries: [...s.entries, entry] })) })
  }

  return (
    <>
      <header className="day-nav">
        <button className="icon-btn" aria-label="Tag zurück" onClick={() => onDay(addDays(day, -1))}><Icon name="back" /></button>
        <h1>{formatDay(day, now)}</h1>
        <button className="icon-btn" aria-label="Tag vor" disabled={day >= now} onClick={() => onDay(addDays(day, 1))}><Icon name="next" /></button>
      </header>

      <section className="card hero" aria-label="Tagesübersicht">
        <Ring share={eaten.kcal / goal.kcal}>
          <strong>{int(Math.abs(left))}</strong>
          <span>{left >= 0 ? 'kcal übrig' : 'kcal über Ziel'}</span>
        </Ring>
        <p className="muted center">{int(eaten.kcal)} von {int(goal.kcal)} kcal gegessen</p>
        <div className="meters">
          <Meter label="Protein" value={eaten.p} goal={goal.p} />
          <Meter label="Kohlenhydrate" value={eaten.c} goal={goal.c} />
          <Meter label="Fett" value={eaten.f} goal={goal.f} />
        </div>
        {day === now && left >= 75 && <button className="soft" onClick={onIdeas}>Was fehlt mir noch?</button>}
      </section>

      {MEALS.map((meal) => {
        const list = entries.filter((e) => e.meal === meal)
        const total = sum(list.map((e) => e.nutrients))
        return (
          <section key={meal} className="card meal">
            <header>
              <h2>{MEAL_NAME[meal]}</h2>
              {list.length > 0 && <span className="muted">{int(total.kcal)} kcal</span>}
              <button className="icon-btn accent" aria-label={`${MEAL_NAME[meal]}: Lebensmittel hinzufügen`} onClick={() => setAdding(meal)}><Icon name="plus" /></button>
            </header>
            {list.length > 0 && (
              <ul className="rows">
                {list.map((e) => (
                  <li key={e.id}>
                    <button onClick={() => setEditing(e)}>
                      <span><b>{e.name}</b><small>{int(e.grams)} g · {summary(e.nutrients).split(' · ')[1]}</small></span>
                      <span className="num">{int(e.nutrients.kcal)}</span>
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </section>
        )
      })}

      {adding && <AddFood day={day} meal={adding} onClose={() => setAdding(null)} />}
      {editing && (
        <Sheet title="Eintrag ändern" onClose={() => setEditing(null)}>
          <AmountForm
            name={editing.name}
            foodId={editing.foodId}
            per100={{
              kcal: (editing.nutrients.kcal / editing.grams) * 100,
              p: editing.nutrients.p === null ? null : (editing.nutrients.p / editing.grams) * 100,
              f: editing.nutrients.f === null ? null : (editing.nutrients.f / editing.grams) * 100,
              c: editing.nutrients.c === null ? null : (editing.nutrients.c / editing.grams) * 100,
            }}
            grams={editing.grams}
            meal={editing.meal}
            submit="Speichern"
            onSubmit={({ grams, meal, nutrients }) => {
              update((s) => ({ ...s, entries: s.entries.map((e) => (e.id === editing.id ? { ...e, grams, meal, nutrients } : e)) }))
              setEditing(null)
            }}
          />
          <button className="danger" onClick={() => remove(editing)}>Eintrag löschen</button>
        </Sheet>
      )}
    </>
  )
}
