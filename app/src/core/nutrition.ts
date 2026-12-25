import type { Activity, Goal, Nutrients, Pace, Profile, Targets } from './types'

/** Aktivitätsfaktoren (PAL): Tagesbedarf = Grundumsatz × Faktor. */
export const ACTIVITY_FACTOR: Record<Activity, number> = { low: 1.4, medium: 1.55, high: 1.7, veryHigh: 1.9 }
export const SURPLUS: Record<Pace, number> = { hold: 0, calm: 0.1, fast: 0.15 }
export const PROTEIN_PER_KG = 1.8
export const FAT_PER_KG = 0.9
/** Die Formel wurde an Erwachsenen entwickelt. */
export const MIN_AGE = 18

/** Grundumsatz nach Mifflin-St Jeor (1990), in kcal pro Tag. */
export function basalRate(sex: Profile['sex'], kg: number, cm: number, age: number): number {
  return 10 * kg + 6.25 * cm - 5 * age + (sex === 'm' ? 5 : -161)
}

const roundTo = (n: number, step: number) => Math.round(n / step) * step

export function maintenance(profile: Profile, kg: number, year: number): number {
  return basalRate(profile.sex, kg, profile.heightCm, year - profile.birthYear) * ACTIVITY_FACTOR[profile.activity]
}

/** Tagesziel: Schätzwert, auf handliche Zahlen gerundet. */
export function calculateTargets(profile: Profile, kg: number, year: number): Targets {
  const kcal = roundTo(maintenance(profile, kg, year) * (1 + SURPLUS[profile.pace]), 10)
  const p = roundTo(kg * PROTEIN_PER_KG, 5)
  const f = roundTo(kg * FAT_PER_KG, 5)
  return { kcal, p, f, c: carbsFor(kcal, p, f) }
}

/** Kohlenhydrate füllen den Rest auf: 4 kcal/g für Protein und Kohlenhydrate, 9 für Fett. */
export function carbsFor(kcal: number, p: number, f: number): number {
  return Math.max(0, Math.round((kcal - 4 * p - 9 * f) / 4))
}

export function forGrams(per100: Nutrients, grams: number): Nutrients {
  const k = grams / 100
  const scale = (v: number | null) => (v === null ? null : v * k)
  return { kcal: per100.kcal * k, p: scale(per100.p), f: scale(per100.f), c: scale(per100.c) }
}

/** Summe ohne Zwischenrundung. Unbekannte Werte zählen als 0. */
export function sum(items: Nutrients[]): Targets {
  const t = { kcal: 0, p: 0, f: 0, c: 0 }
  for (const n of items) {
    t.kcal += n.kcal
    t.p += n.p ?? 0
    t.f += n.f ?? 0
    t.c += n.c ?? 0
  }
  return t
}

/** Das Ziel, das an diesem Tag galt. */
export function goalFor(goals: Goal[], day: string): Goal | null {
  const sorted = [...goals].sort((a, b) => a.from.localeCompare(b.from))
  return sorted.filter((g) => g.from <= day).at(-1) ?? sorted[0] ?? null
}

/** Neues Ziel ab `day`, ersetzt ein Ziel vom selben Tag. */
export function withGoal(goals: Goal[], targets: Targets, day: string): Goal[] {
  return [...goals.filter((g) => g.from !== day), { ...targets, from: day }].sort((a, b) => a.from.localeCompare(b.from))
}
