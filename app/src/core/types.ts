/** Nährwerte. `null` heißt: In der Quelle steht kein Wert (nicht dasselbe wie 0). */
export interface Nutrients {
  kcal: number
  p: number | null
  f: number | null
  c: number | null
}

export interface Portion {
  label: string
  grams: number
}

/** Ein Lebensmittel. Nährwerte immer pro 100 g. */
export interface Food {
  id: string
  name: string
  /** Genaue Bezeichnung aus der Quelle, falls `name` ein Alltagsname ist. */
  detail?: string
  aliases?: string[]
  portions?: Portion[]
  per100: Nutrients
  own?: boolean
}

export const MEALS = ['breakfast', 'lunch', 'dinner', 'snack'] as const
export type Meal = (typeof MEALS)[number]

/** Tagebucheintrag. Speichert die Nährwerte der gegessenen Menge fest mit,
 *  damit alte Tage sich nie ändern, wenn ein Lebensmittel später geändert wird. */
export interface Entry {
  id: string
  date: string
  meal: Meal
  foodId: string
  name: string
  grams: number
  nutrients: Nutrients
  /** Von der KI aus einem Foto geschätzt, keine Werte aus einer Datenbank. */
  estimated?: boolean
}

export type Sex = 'm' | 'f'
export type Activity = 'low' | 'medium' | 'high' | 'veryHigh'
export type Pace = 'hold' | 'calm' | 'fast'

export interface Profile {
  sex: Sex
  birthYear: number
  heightCm: number
  activity: Activity
  pace: Pace
}

export interface Targets {
  kcal: number
  p: number
  f: number
  c: number
}

/** Tagesziel, gültig ab `from`. So behalten alte Tage ihr damaliges Ziel. */
export interface Goal extends Targets {
  from: string
}

export interface Weight {
  date: string
  kg: number
}

/** Selbst angelegt oder gescannt. Bleibt nur auf diesem Gerät. */
export interface OwnFood {
  id: string
  name: string
  per100: Nutrients
  barcode?: string
  /** Vorausgefüllt aus Open Food Facts und vom Nutzer geprüft. */
  fromOpenFoodFacts?: boolean
}

export const MUSCLES = ['Brust', 'Rücken', 'Schultern', 'Bizeps', 'Trizeps', 'Unterarme', 'Beine', 'Po', 'Waden', 'Bauch', 'Ganzkörper', 'Cardio'] as const
export type Muscle = (typeof MUSCLES)[number]

/** Was man pro Satz einträgt: Gewicht und Wiederholungen, nur Wiederholungen
 *  (Zusatzgewicht möglich), Haltezeit oder Dauer und Strecke. */
export const KINDS = ['weight', 'body', 'time', 'cardio'] as const
export type Kind = (typeof KINDS)[number]

export interface Exercise {
  id: string
  name: string
  muscle: Muscle
  kind: Kind
  equipment?: string
  aliases?: string[]
  own?: boolean
}

export type SetField = 'kg' | 'reps' | 'sec' | 'min' | 'km'
export type WorkoutSet = { done: boolean } & Partial<Record<SetField, number>>

/** Name und Art werden mitgespeichert, damit alte Trainings immer lesbar bleiben. */
export interface WorkoutExercise {
  exerciseId: string
  name: string
  kind: Kind
  sets: WorkoutSet[]
}

export interface Workout {
  id: string
  date: string
  name: string
  finished: boolean
  exercises: WorkoutExercise[]
}

export interface State {
  version: 1
  profile: Profile | null
  goals: Goal[]
  entries: Entry[]
  ownFoods: OwnFood[]
  weights: Weight[]
  workouts: Workout[]
  ownExercises: Exercise[]
  lastBackup: string | null
}

export const emptyState = (): State => ({
  version: 1,
  profile: null,
  goals: [],
  entries: [],
  ownFoods: [],
  weights: [],
  workouts: [],
  ownExercises: [],
  lastBackup: null,
})
