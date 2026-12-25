import type { Meal, Nutrients } from '../core/types'

const whole = new Intl.NumberFormat('de-DE', { maximumFractionDigits: 0 })
const one = new Intl.NumberFormat('de-DE', { maximumFractionDigits: 1 })
const oneFixed = new Intl.NumberFormat('de-DE', { minimumFractionDigits: 1, maximumFractionDigits: 1 })

export const int = (n: number) => whole.format(Math.round(n) + 0)
export const dec = (n: number) => one.format(n)
export const kg = (n: number) => oneFixed.format(n)
export const gramsOf = (n: number | null) => (n === null ? 'unbekannt' : `${dec(n)} g`)
export const signed = (n: number, digits = 1) =>
  `${n < 0 ? '−' : '+'}${Math.abs(n).toLocaleString('de-DE', { minimumFractionDigits: digits, maximumFractionDigits: digits })}`

export const MEAL_NAME: Record<Meal, string> = { breakfast: 'Frühstück', lunch: 'Mittagessen', dinner: 'Abendessen', snack: 'Snacks' }

export const summary = (n: Nutrients) => `${int(n.kcal)} kcal · ${n.p === null ? '?' : int(n.p)} g Protein`

export function mealForNow(hour = new Date().getHours()): Meal {
  if (hour >= 4 && hour < 11) return 'breakfast'
  if (hour >= 11 && hour < 15) return 'lunch'
  if (hour >= 17 && hour < 22) return 'dinner'
  return 'snack'
}

/** Versteht "70,5" und "70.5". Alles andere ist keine Zahl. */
export function parseNumber(text: string): number | null {
  const t = text.trim().replace(',', '.')
  return /^\d+(\.\d*)?$|^\.\d+$/.test(t) ? Number(t) : null
}
