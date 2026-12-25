import { isValidDay } from './dates'
import { emptyState, KINDS, MEALS, MUSCLES, type Nutrients, type State } from './types'

type Obj = Record<string, unknown>

const isObj = (v: unknown): v is Obj => typeof v === 'object' && v !== null && !Array.isArray(v)
const num = (v: unknown, min: number, max: number): v is number =>
  typeof v === 'number' && Number.isFinite(v) && v >= min && v <= max
const str = (v: unknown): v is string => typeof v === 'string' && v.length > 0 && v.length <= 300
const oneOf = (v: unknown, options: readonly string[]) => typeof v === 'string' && options.includes(v)

const nutrients = (v: unknown): v is Nutrients =>
  isObj(v) && num(v.kcal, 0, 100_000) && [v.p, v.f, v.c].every((x) => x === null || num(x, 0, 20_000))

const optional = (v: unknown, ok: (v: unknown) => boolean) => v === undefined || ok(v)
const bool = (v: unknown) => typeof v === 'boolean'
const listOf = (v: unknown, ok: (v: unknown) => boolean) => Array.isArray(v) && v.every(ok)

const workoutSet = (v: unknown) =>
  isObj(v) && bool(v.done) && [v.kg, v.reps, v.sec, v.min, v.km].every((x) => optional(x, (n) => num(n, 0, 100_000)))
const workoutExercise = (v: unknown) =>
  isObj(v) && str(v.exerciseId) && str(v.name) && oneOf(v.kind, KINDS) && listOf(v.sets, workoutSet)

const checks: Record<'goals' | 'entries' | 'ownFoods' | 'weights' | 'workouts' | 'ownExercises', (v: unknown) => boolean> = {
  goals: (v) => isObj(v) && isValidDay(v.from) && num(v.kcal, 500, 10_000) && [v.p, v.f, v.c].every((x) => num(x, 0, 2000)),
  entries: (v) =>
    isObj(v) && str(v.id) && isValidDay(v.date) && oneOf(v.meal, MEALS) && str(v.foodId) && str(v.name) &&
    num(v.grams, 0.1, 10_000) && nutrients(v.nutrients) && optional(v.estimated, bool),
  ownFoods: (v) =>
    isObj(v) && str(v.id) && str(v.name) && nutrients(v.per100) &&
    (v.barcode === undefined || str(v.barcode)) &&
    (v.fromOpenFoodFacts === undefined || typeof v.fromOpenFoodFacts === 'boolean'),
  weights: (v) => isObj(v) && isValidDay(v.date) && num(v.kg, 20, 400),
  workouts: (v) =>
    isObj(v) && str(v.id) && isValidDay(v.date) && str(v.name) && bool(v.finished) && listOf(v.exercises, workoutExercise),
  ownExercises: (v) => isObj(v) && str(v.id) && str(v.name) && oneOf(v.muscle, MUSCLES) && oneOf(v.kind, KINDS),
}

const profile = (v: unknown) =>
  v === null ||
  (isObj(v) && oneOf(v.sex, ['m', 'f']) && num(v.birthYear, 1900, 2100) && num(v.heightCm, 100, 250) &&
    oneOf(v.activity, ['low', 'medium', 'high', 'veryHigh']) && oneOf(v.pace, ['hold', 'calm', 'fast']))

/** Prüft fremde Daten vollständig, bevor sie die App berühren. */
export function parseState(input: unknown): State {
  if (!isObj(input)) throw new Error('Das ist keine BulkBuddy-Datei.')
  // Ältere Stände kennen noch kein Training: fehlende Listen leer ergänzen.
  const { workouts, ownExercises } = emptyState()
  const v: Obj = { workouts, ownExercises, ...input }
  if (v.version !== 1) throw new Error('Diese Datei stammt aus einer anderen Version von BulkBuddy.')
  if (!profile(v.profile)) throw new Error('Das Profil in der Datei ist beschädigt.')
  for (const [key, ok] of Object.entries(checks)) {
    const list = v[key]
    if (!Array.isArray(list) || !list.every(ok)) throw new Error('Die Datei ist beschädigt oder unvollständig.')
  }
  if (v.lastBackup !== null && !isValidDay(v.lastBackup)) throw new Error('Die Datei ist beschädigt oder unvollständig.')
  return v as unknown as State
}

export function parseBackup(text: string): State {
  let json: unknown
  try {
    json = JSON.parse(text)
  } catch {
    throw new Error('Das ist keine BulkBuddy-Datei.')
  }
  return parseState(json)
}
