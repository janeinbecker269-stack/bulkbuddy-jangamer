import { describe, expect, it } from 'vitest'
import { emptyState, type Profile, type State } from '../src/core/types'
import { addDays, dayNumber, isValidDay, isoDay } from '../src/core/dates'
import { basalRate, calculateTargets, carbsFor, forGrams, goalFor, sum, withGoal } from '../src/core/nutrition'
import { weeklyRate, withAverage } from '../src/core/weight'
import { parseBackup, parseState } from '../src/core/backup'

const profile: Profile = { sex: 'm', birthYear: 2008, heightCm: 180, activity: 'medium', pace: 'calm' }

describe('Kalorienziel', () => {
  it('rechnet den Grundumsatz nach Mifflin-St Jeor', () => {
    expect(basalRate('m', 70, 180, 18)).toBe(1740) // 700 + 1125 - 90 + 5
    expect(basalRate('f', 60, 165, 30)).toBe(1320.25) // 600 + 1031,25 - 150 - 161
  })
  it('rechnet das Tagesziel von Hand nachvollziehbar', () => {
    // 1740 × 1,55 = 2697; +10 % = 2966,7 → 2970. Protein 126 → 125, Fett 63 → 65
    expect(calculateTargets(profile, 70, 2026)).toEqual({ kcal: 2970, p: 125, f: 65, c: 471 })
  })
  it('Makros ergeben zusammen wieder die Kalorien', () => {
    for (const kg of [50, 70, 95, 140]) {
      const t = calculateTargets(profile, kg, 2026)
      expect(Math.abs(4 * t.p + 9 * t.f + 4 * t.c - t.kcal)).toBeLessThanOrEqual(2)
    }
  })
  it('Kohlenhydrate werden nie negativ', () => expect(carbsFor(1000, 200, 100)).toBe(0))
})

describe('Nährwerte', () => {
  it('skaliert auf Gramm, unbekannt bleibt unbekannt', () => {
    expect(forGrams({ kcal: 200, p: 10, f: null, c: 0 }, 50)).toEqual({ kcal: 100, p: 5, f: null, c: 0 })
  })
  it('summiert ohne Zwischenrundung', () => {
    const third = { kcal: 100 / 3, p: 1 / 3, f: null, c: 1 }
    const t = sum([third, third, third])
    expect(t.kcal).toBeCloseTo(100, 9)
    expect(t.p).toBeCloseTo(1, 9)
    expect(t.f).toBe(0)
  })
})

describe('Ziel-Verlauf', () => {
  const t = (kcal: number) => ({ kcal, p: 1, f: 1, c: 1 })
  it('alte Tage behalten ihr altes Ziel', () => {
    const goals = withGoal(withGoal([], t(2500), '2026-01-01'), t(2800), '2026-02-01')
    expect(goalFor(goals, '2026-01-31')?.kcal).toBe(2500)
    expect(goalFor(goals, '2026-02-01')?.kcal).toBe(2800)
    expect(goalFor(goals, '2025-12-31')?.kcal).toBe(2500)
    expect(goalFor([], '2026-01-01')).toBeNull()
  })
  it('zweimal am selben Tag ersetzt statt verdoppelt', () => {
    const goals = withGoal(withGoal([], t(2500), '2026-01-01'), t(2600), '2026-01-01')
    expect(goals.map((g) => g.kcal)).toEqual([2600])
  })
})

describe('Datum', () => {
  it('nutzt Ortszeit, auch kurz nach Mitternacht', () => expect(isoDay(new Date(2026, 6, 1, 0, 5))).toBe('2026-07-01'))
  it('springt über Zeitumstellung, Monat und Schaltjahr', () => {
    expect(addDays('2026-03-28', 1)).toBe('2026-03-29')
    expect(addDays('2026-03-29', 1)).toBe('2026-03-30')
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01')
    expect(addDays('2028-02-28', 1)).toBe('2028-02-29')
    expect(dayNumber('2026-03-30') - dayNumber('2026-03-28')).toBe(2)
  })
  it('erkennt ungültige Tage', () => {
    expect(isValidDay('2026-02-30')).toBe(false)
    expect(isValidDay('2026-02-28')).toBe(true)
    expect(isValidDay('gestern')).toBe(false)
  })
})

describe('Gewicht', () => {
  const series = (n: number, f: (i: number) => number) =>
    Array.from({ length: n }, (_, i) => ({ date: addDays('2026-01-01', i), kg: f(i) }))
  it('mittelt genau die letzten 7 Tage', () => {
    const t = withAverage(series(10, (i) => i))
    expect(t[0]!.avg).toBe(0)
    expect(t[9]!.avg).toBe(6) // Tage 3 bis 9
  })
  it('mittelt nach Kalendertagen, nicht nach Anzahl', () => {
    const t = withAverage([{ date: '2026-01-20', kg: 80 }, { date: '2026-01-01', kg: 70 }])
    expect(t.map((x) => x.avg)).toEqual([70, 80])
  })
  it('erkennt die Zunahme pro Woche trotz Schwankungen', () => {
    expect(weeklyRate(series(28, (i) => 70 + (0.3 / 7) * i))).toBeCloseTo(0.3, 6)
    expect(weeklyRate(series(28, (i) => 70 + (0.3 / 7) * i + (i % 2 ? 0.5 : -0.5)))!).toBeCloseTo(0.3, 1)
  })
  it('sagt nichts, wenn zu wenig Daten da sind', () => {
    expect(weeklyRate([])).toBeNull()
    expect(weeklyRate(series(4, () => 70))).toBeNull()
    expect(weeklyRate(series(8, () => 70))).toBeNull()
  })
})

describe('Backup', () => {
  const full: State = {
    ...emptyState(),
    profile,
    goals: [{ from: '2026-01-01', kcal: 2970, p: 125, f: 65, c: 471 }],
    entries: [{ id: 'a', date: '2026-01-01', meal: 'snack', foodId: 'X', name: 'Test', grams: 50, nutrients: { kcal: 100, p: 1, f: null, c: 2 } }],
    ownFoods: [{ id: 'own-1', name: 'Whey', per100: { kcal: 380, p: 75, f: 6, c: 7 } }],
    weights: [{ date: '2026-01-01', kg: 70.5 }],
    lastBackup: '2026-01-02',
  }
  it('überlebt Speichern und Laden unverändert', () => expect(parseBackup(JSON.stringify(full))).toEqual(full))
  it('lehnt kaputte Dateien ab', () => {
    for (const bad of ['', '{', '[]', 'null', '{"version":2}', JSON.stringify({ ...full, entries: 'x' })]) expect(() => parseBackup(bad)).toThrow()
    expect(() => parseState({ ...full, weights: [{ date: '2026-01-01', kg: 'viel' }] })).toThrow()
    expect(() => parseState({ ...full, entries: [{ ...full.entries[0], grams: -5 }] })).toThrow()
    expect(() => parseState({ ...full, entries: [{ ...full.entries[0], date: '2026-13-01' }] })).toThrow()
  })
})
