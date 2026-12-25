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

export interface State {
  version: 1
  profile: Profile | null
  goals: Goal[]
  entries: Entry[]
  ownFoods: OwnFood[]
  weights: Weight[]
  lastBackup: string | null
}

export const emptyState = (): State => ({
  version: 1,
  profile: null,
  goals: [],
  entries: [],
  ownFoods: [],
  weights: [],
  lastBackup: null,
})
