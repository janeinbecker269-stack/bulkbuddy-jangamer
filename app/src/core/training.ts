import { normalize } from './search'
import type { Exercise, Kind, Muscle, SetField, Workout, WorkoutExercise, WorkoutSet } from './types'

/** Eingabefelder je Übungsart. Ohne Pflichtfelder lässt sich ein Satz nicht abhaken. */
export const FIELDS: Record<Kind, { field: SetField; label: string; unit: string; required: boolean; max: number }[]> = {
  weight: [
    { field: 'kg', label: 'Gewicht', unit: 'kg', required: true, max: 1000 },
    { field: 'reps', label: 'Wiederholungen', unit: 'Wdh.', required: true, max: 1000 },
  ],
  body: [
    { field: 'reps', label: 'Wiederholungen', unit: 'Wdh.', required: true, max: 1000 },
    { field: 'kg', label: 'Zusatzgewicht', unit: '+ kg', required: false, max: 500 },
  ],
  time: [
    { field: 'sec', label: 'Sekunden', unit: 'Sek.', required: true, max: 36_000 },
    { field: 'kg', label: 'Zusatzgewicht', unit: '+ kg', required: false, max: 500 },
  ],
  cardio: [
    { field: 'min', label: 'Minuten', unit: 'Min.', required: true, max: 1440 },
    { field: 'km', label: 'Kilometer', unit: 'km', required: false, max: 1000 },
  ],
}

/** 0 kg ist erlaubt (leere Maschine), 0 Wiederholungen nicht. */
export const isComplete = (kind: Kind, set: WorkoutSet) =>
  FIELDS[kind].every(({ field, required }) => {
    const v = set[field]
    return !required || (v !== undefined && (field === 'kg' || v > 0))
  })

const n = (v: number) => v.toLocaleString('de-DE', { maximumFractionDigits: 2 })

export function describeSet(kind: Kind, s: WorkoutSet): string {
  const extra = s.kg ? ` + ${n(s.kg)} kg` : ''
  if (kind === 'weight') return `${n(s.kg ?? 0)} kg × ${n(s.reps ?? 0)}`
  if (kind === 'body') return `${n(s.reps ?? 0)} Wdh.${extra}`
  if (kind === 'time') return `${n(s.sec ?? 0)} Sek.${extra}`
  return `${n(s.min ?? 0)} Min.${s.km ? ` · ${n(s.km)} km` : ''}`
}

const newestFirst = (a: Workout, b: Workout) => b.date.localeCompare(a.date)

/** Alle abgeschlossenen Trainings mit dieser Übung, neueste zuerst. */
export function historyOf(workouts: Workout[], exerciseId: string): { date: string; sets: WorkoutSet[] }[] {
  return workouts
    .filter((w) => w.finished)
    .toReversed()
    .sort(newestFirst)
    .flatMap((w) => w.exercises.filter((e) => e.exerciseId === exerciseId).map((e) => ({ date: w.date, sets: e.sets.filter((s) => s.done) })))
    .filter((h) => h.sets.length > 0)
}

/** Bester Satz: meiste kg, bei Gleichstand mehr Wiederholungen. Sonst meiste Wiederholungen, Zeit oder Strecke. */
export function bestSet(kind: Kind, sets: WorkoutSet[]): WorkoutSet | null {
  const order: SetField[] = kind === 'weight' || kind === 'body' ? ['kg', 'reps'] : kind === 'time' ? ['kg', 'sec'] : ['km', 'min']
  let best: WorkoutSet | null = null
  for (const s of sets) {
    if (!best) best = s
    else for (const f of order) {
      const d = (s[f] ?? 0) - (best[f] ?? 0)
      if (d > 0) best = s
      if (d !== 0) break
    }
  }
  return best
}

const asTodo = (s: WorkoutSet): WorkoutSet => ({ ...s, done: false })

/** Neue Übung im Training: Werte vom letzten Mal stehen schon da, müssen aber abgehakt werden. */
export function addExercise(exercise: Exercise, workouts: Workout[]): WorkoutExercise {
  const last = historyOf(workouts, exercise.id)[0]
  return { exerciseId: exercise.id, name: exercise.name, kind: exercise.kind, sets: last ? last.sets.map(asTodo) : [{ done: false }] }
}

export function repeatWorkout(w: Workout, id: string, date: string): Workout {
  return { id, date, name: w.name, finished: false, exercises: w.exercises.map((e) => ({ ...e, sets: e.sets.map(asTodo) })) }
}

/** Beim Abschließen bleiben nur abgehakte Sätze. `null`, wenn nichts abgehakt ist. */
export function finishWorkout(w: Workout): Workout | null {
  const exercises = w.exercises.map((e) => ({ ...e, sets: e.sets.filter((s) => s.done) })).filter((e) => e.sets.length > 0)
  return exercises.length === 0 ? null : { ...w, exercises, finished: true }
}

export function totals(w: Workout) {
  const done = w.exercises.flatMap((e) => e.sets.filter((s) => s.done).map((s) => ({ kind: e.kind, s })))
  return {
    exercises: w.exercises.filter((e) => e.sets.some((s) => s.done)).length,
    sets: done.length,
    /** Bewegtes Gewicht, nur bei Übungen mit Gewicht. */
    volume: done.reduce((sum, { kind, s }) => sum + (kind === 'weight' ? (s.kg ?? 0) * (s.reps ?? 0) : 0), 0),
  }
}

/** Bei gleich guten Treffern gilt die Reihenfolge im Katalog: gängige Übungen zuerst. */
export function findExercises(all: Exercise[], query: string, muscle: Muscle | null): Exercise[] {
  const tokens = normalize(query).split(' ').filter(Boolean)
  return all
    .filter((e) => !muscle || e.muscle === muscle)
    .map((e) => {
      const name = normalize(e.name)
      const compact = name.replaceAll(' ', '')
      const rest = normalize([...(e.aliases ?? []), e.muscle, e.equipment ?? ''].join(' '))
      const hit = tokens.every((t) => name.includes(t) || compact.includes(t) || rest.includes(t))
      const score = !hit ? -1 : tokens.length === 0 ? 0 : (name.startsWith(tokens[0]!) ? 2 : 0) + (tokens.every((t) => name.includes(t)) ? 1 : 0)
      return { e, score }
    })
    .filter((x) => x.score >= 0)
    .sort((a, b) => b.score - a.score)
    .map((x) => x.e)
}
