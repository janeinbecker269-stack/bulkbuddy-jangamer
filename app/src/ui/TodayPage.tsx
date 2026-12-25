import { useState } from 'react'
import { addDays, formatDay } from '../core/dates'
import { goalFor, sum } from '../core/nutrition'
import { MEALS, type Entry, type Meal } from '../core/types'
import { update, useAppState } from '../store'
import { Icon, Meter, Ring, Sheet } from './components'
import { AmountForm } from './AmountForm'
import { int, MEAL_NAME, summary } from './format'
import { SuggestSheet } from './SuggestSheet'
import { useToast } from './toast'
import { workoutSummary } from './TrainingPage'

export function TodayPage({ now, day, onDay, onAdd, onTraining }: {
  now: string
  day: string
  onDay: (d: string) => void
  onAdd: (m: Meal) => void
  onTraining: () => void
}) {
  const state = useAppState()
  const toast = useToast()
  const [ideas, setIdeas] = useState(false)
  const [open, setOpen] = useState<Meal | null>(null)
  const [editing, setEditing] = useState<Entry | null>(null)

  const goal = goalFor(state.goals, day)!
  const entries = state.entries.filter((e) => e.date === day)
  const eaten = sum(entries.map((e) => e.nutrients))
  const left = goal.kcal - eaten.kcal
  const workouts = state.workouts.filter((w) => w.date === day)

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
        <div className="hero-row">
          <Ring share={eaten.kcal / goal.kcal}>
            <strong>{int(Math.abs(left))}</strong>
            <span>{left >= 0 ? 'kcal übrig' : 'kcal drüber'}</span>
          </Ring>
          <div className="meters">
            <Meter label="Protein" value={eaten.p} goal={goal.p} />
            <Meter label="Kohlenh." value={eaten.c} goal={goal.c} />
            <Meter label="Fett" value={eaten.f} goal={goal.f} />
          </div>
        </div>
        <p className="muted center">{int(eaten.kcal)} von {int(goal.kcal)} kcal gegessen</p>
        {day === now && left >= 75 && <button className="soft" onClick={() => setIdeas(true)}>Was fehlt mir noch?</button>}
      </section>

      <section className="card meals" aria-label="Mahlzeiten">
        {MEALS.map((meal) => {
          const list = entries.filter((e) => e.meal === meal)
          const expanded = open === meal && list.length > 0
          const title = (
            <span>
              <b>{MEAL_NAME[meal]}</b>
              {list.length > 0 && !expanded && <small>{list.map((e) => e.name).join(', ')}</small>}
            </span>
          )
          return (
            <div key={meal} className="meal">
              <div className="meal-head">
                {list.length > 0 ? (
                  <button className="meal-title" aria-expanded={expanded} onClick={() => setOpen(expanded ? null : meal)}>
                    {title}
                    <span className="num">{int(sum(list.map((e) => e.nutrients)).kcal)} kcal</span>
                  </button>
                ) : (
                  <div className="meal-title">{title}</div>
                )}
                <button className="icon-btn accent" aria-label={`${MEAL_NAME[meal]}: Lebensmittel hinzufügen`} onClick={() => onAdd(meal)}><Icon name="plus" size={20} /></button>
              </div>
              {expanded && (
                <ul className="rows">
                  {list.map((e) => (
                    <li key={e.id}>
                      <button onClick={() => setEditing(e)}>
                        <span><b>{e.name}</b><small>{int(e.grams)} g · {summary(e.nutrients).split(' · ')[1]}{e.estimated && ' · geschätzt'}</small></span>
                        <span className="num">{int(e.nutrients.kcal)}</span>
                      </button>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          )
        })}
      </section>

      {(workouts.length > 0 || day === now) && (
        <button className="card link-card" onClick={onTraining}>
          <Icon name="training" />
          <span>
            <b>{workouts[0]?.name ?? 'Training'}</b>
            <small>{workouts.length === 0 ? 'Heute noch nichts eingetragen' : workouts.map((w) => (w.finished ? workoutSummary(w) : 'läuft gerade')).join(', ')}</small>
          </span>
          <Icon name="next" size={18} />
        </button>
      )}

      {ideas && <SuggestSheet now={now} onClose={() => setIdeas(false)} />}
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
