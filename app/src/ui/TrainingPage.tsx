import { useState } from 'react'
import { formatDay } from '../core/dates'
import { finishWorkout, repeatWorkout, totals } from '../core/training'
import type { Workout } from '../core/types'
import { newId, update, useAppState } from '../store'
import { Icon, Sheet } from './components'
import { int } from './format'
import { useToast } from './toast'
import { WorkoutEditor } from './WorkoutEditor'

const change = (w: Workout) => update((s) => ({ ...s, workouts: s.workouts.map((o) => (o.id === w.id ? w : o)) }))
const add = (w: Workout) => update((s) => ({ ...s, workouts: [...s.workouts, w] }))
const drop = (id: string) => update((s) => ({ ...s, workouts: s.workouts.filter((o) => o.id !== id) }))

export function workoutSummary(w: Workout): string {
  const t = totals(w)
  const parts = [`${t.exercises} ${t.exercises === 1 ? 'Übung' : 'Übungen'}`, `${t.sets} ${t.sets === 1 ? 'Satz' : 'Sätze'}`]
  if (t.volume > 0) parts.push(`${int(t.volume)} kg bewegt`)
  return parts.join(' · ')
}

export function TrainingPage({ now }: { now: string }) {
  const { workouts } = useAppState()
  const toast = useToast()
  const [open, setOpen] = useState<string | null>(null)
  const [all, setAll] = useState(false)
  const active = workouts.find((w) => !w.finished)
  const done = workouts.filter((w) => w.finished).toReversed().sort((a, b) => b.date.localeCompare(a.date))
  const viewed = done.find((w) => w.id === open)

  const remove = (w: Workout) => {
    drop(w.id)
    setOpen(null)
    toast({ text: 'Training gelöscht', undo: () => add(w) })
  }

  const finish = (w: Workout) => {
    const result = finishWorkout(w)
    if (!result) return toast({ text: 'Hake zuerst mindestens einen Satz ab' })
    const skipped = w.exercises.flatMap((e) => e.sets).length - totals(w).sets
    if (skipped > 0 && !confirm(`${skipped === 1 ? 'Ein Satz ist' : `${skipped} Sätze sind`} nicht abgehakt und ${skipped === 1 ? 'wird' : 'werden'} nicht gespeichert. Trotzdem beenden?`)) return
    change(result)
    scrollTo(0, 0)
    toast({ text: 'Stark! Training gespeichert' })
  }

  if (active) {
    return (
      <>
        <h1>Training läuft</h1>
        <WorkoutEditor workout={active} now={now} onChange={change} />
        <button className="primary" onClick={() => finish(active)}>Training beenden</button>
        <button className="danger" onClick={() => remove(active)}>Verwerfen</button>
      </>
    )
  }

  return (
    <>
      <h1>Training</h1>
      <button className="primary" onClick={() => add({ id: newId(), date: now, name: 'Training', finished: false, exercises: [] })}>Neues Training starten</button>
      {done.length === 0 ? (
        <p className="empty">Trag deine Übungen, Gewichte und Wiederholungen ein. Beim nächsten Mal siehst du, was du zuletzt geschafft hast.</p>
      ) : (
        <section className="card">
          <h2>Bisherige Trainings</h2>
          <ul className="rows plain workouts">
            {(all ? done : done.slice(0, 10)).map((w) => (
              <li key={w.id}>
                <button className="grow" onClick={() => setOpen(w.id)}>
                  <b>{w.name}</b>
                  <small>{formatDay(w.date, now)} · {workoutSummary(w)}</small>
                </button>
                <button className="soft slim" aria-label={`Noch mal: ${w.name}, ${formatDay(w.date, now)}`} onClick={() => { add(repeatWorkout(w, newId(), now)); scrollTo(0, 0) }}><Icon name="repeat" size={18} /> Noch mal</button>
              </li>
            ))}
          </ul>
          {done.length > 10 && <button className="ghost" onClick={() => setAll(!all)}>{all ? 'Weniger zeigen' : `Alle ${done.length} zeigen`}</button>}
        </section>
      )}
      <p className="muted center">Training ändert dein Kalorienziel nicht. Es steckt schon in deiner Aktivität im Profil.</p>
      {viewed && (
        <Sheet title={formatDay(viewed.date, now)} onClose={() => {
          const kept = finishWorkout(viewed)
          if (kept) change(kept)
          setOpen(null)
        }}>
          <WorkoutEditor workout={viewed} now={now} onChange={change} />
          <button className="danger" onClick={() => remove(viewed)}>Training löschen</button>
        </Sheet>
      )}
    </>
  )
}
