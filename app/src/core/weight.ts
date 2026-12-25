import { dayNumber } from './dates'
import type { Weight } from './types'

export interface TrendPoint extends Weight {
  /** Mittelwert aller Messungen der letzten 7 Tage bis einschließlich diesem Tag. */
  avg: number
}

export function withAverage(weights: Weight[]): TrendPoint[] {
  const sorted = [...weights].sort((a, b) => a.date.localeCompare(b.date))
  return sorted.map((w) => {
    const end = dayNumber(w.date)
    const window = sorted.filter((o) => dayNumber(o.date) <= end && dayNumber(o.date) > end - 7)
    return { ...w, avg: window.reduce((s, o) => s + o.kg, 0) / window.length }
  })
}

/** Zunahme in kg pro Woche als Ausgleichsgerade über die letzten 28 Tage.
 *  Erst ab 5 Messungen über mindestens 10 Tage, sonst wäre es nur Wasserschwankung. */
export function weeklyRate(weights: Weight[]): number | null {
  if (weights.length === 0) return null
  const last = Math.max(...weights.map((w) => dayNumber(w.date)))
  const pts = weights.map((w) => ({ x: dayNumber(w.date), y: w.kg })).filter((p) => p.x > last - 28)
  const span = last - Math.min(...pts.map((p) => p.x))
  if (pts.length < 5 || span < 10) return null
  const mx = pts.reduce((s, p) => s + p.x, 0) / pts.length
  const my = pts.reduce((s, p) => s + p.y, 0) / pts.length
  const slope = pts.reduce((s, p) => s + (p.x - mx) * (p.y - my), 0) / pts.reduce((s, p) => s + (p.x - mx) ** 2, 0)
  return slope * 7
}
