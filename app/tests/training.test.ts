import { describe, expect, it } from 'vitest'
import { parseState } from '../src/core/backup'
import { addExercise, bestSet, describeSet, findExercises, finishWorkout, historyOf, isComplete, repeatWorkout, totals } from '../src/core/training'
import { emptyState, KINDS, MUSCLES, type Workout } from '../src/core/types'
import { exercises } from '../src/data/exercises'

const w = (id: string, date: string, kg: number[], finished = true): Workout => ({
  id, date, name: 'Push', finished,
  exercises: [{ exerciseId: 'bankdrucken', name: 'Bankdrücken', kind: 'weight', sets: kg.map((k) => ({ kg: k, reps: 8, done: true })) }],
})
const top = (q: string) => findExercises(exercises, q, null)[0]?.name

describe('Übungskatalog', () => {
  it('ist eindeutig und vollständig ausgefüllt', () => {
    expect(new Set(exercises.map((e) => e.id)).size).toBe(exercises.length)
    for (const e of exercises) {
      expect(KINDS, e.name).toContain(e.kind)
      expect(e.name).toBeTruthy()
    }
    for (const m of MUSCLES) expect(exercises.filter((e) => e.muscle === m).length, m).toBeGreaterThan(5)
  })
  it('Kennungen bleiben stabil, sonst verlieren alte Trainings ihren Verlauf', () => {
    for (const id of ['bankdrucken', 'kniebeugen', 'kreuzheben', 'latziehen', 'klimmzuge', 'laufband', 'plank'])
      expect(exercises.some((e) => e.id === id), id).toBe(true)
  })
  it.each([['bankdr', 'Bankdrücken'], ['squat', 'Belt Squat'], ['kniebeuge', 'Kniebeugen'], ['bench press flachbank', 'Bankdrücken'], ['deadlift', 'Kreuzheben'], ['latzug', 'Latzug-Maschine'], ['push up', 'Liegestütze']])(
    '„%s" findet %s', (q, name) => expect(findExercises(exercises, q, null).map((e) => e.name)).toContain(name))
  it('beste Treffer zuerst, Filter wirkt', () => {
    expect(top('bankdrücken')).toBe('Bankdrücken')
    expect(top('Kniebeugen')).toBe('Kniebeugen')
    expect(top('')).toBe('Bankdrücken')
    expect(findExercises(exercises, 'xyz', null)).toEqual([])
    expect(findExercises(exercises, '', 'Waden').every((e) => e.muscle === 'Waden')).toBe(true)
  })
})

describe('Trainingstagebuch', () => {
  const bench = exercises.find((e) => e.id === 'bankdrucken')!
  it('zeigt das letzte Mal, laufende Trainings zählen nicht', () => {
    const all = [w('1', '2026-12-10', [60]), w('2', '2026-12-17', [62.5, 65]), w('3', '2026-12-24', [100], false)]
    expect(historyOf(all, 'bankdrucken').map((h) => h.date)).toEqual(['2026-12-17', '2026-12-10'])
    expect(addExercise(bench, all).sets).toEqual([{ kg: 62.5, reps: 8, done: false }, { kg: 65, reps: 8, done: false }])
    expect(addExercise(bench, []).sets).toEqual([{ done: false }])
  })
  it('zwei Trainings am selben Tag: das später angelegte ist das letzte', () => {
    expect(historyOf([w('1', '2026-12-10', [60]), w('2', '2026-12-10', [70])], 'bankdrucken')[0]!.sets[0]!.kg).toBe(70)
  })
  it('speichert nur abgehakte Sätze', () => {
    const x = w('1', '2026-12-10', [60, 65])
    x.exercises[0]!.sets[1]!.done = false
    expect(finishWorkout(x)!.exercises[0]!.sets).toHaveLength(1)
    expect(finishWorkout(repeatWorkout(x, '2', '2026-12-12'))).toBeNull()
  })
  it('rechnet Summen und den besten Satz', () => {
    expect(totals(w('1', '2026-12-10', [60, 65]))).toEqual({ exercises: 1, sets: 2, volume: 1000 })
    expect(bestSet('weight', [{ kg: 60, reps: 12, done: true }, { kg: 80, reps: 3, done: true }, { kg: 80, reps: 5, done: true }])).toMatchObject({ kg: 80, reps: 5 })
    expect(bestSet('body', [{ reps: 8, done: true }, { reps: 12, done: true }])).toMatchObject({ reps: 12 })
  })
  it('verlangt sinnvolle Eingaben', () => {
    expect(isComplete('weight', { reps: 8, done: false })).toBe(false)
    expect(isComplete('weight', { kg: 0, reps: 8, done: false })).toBe(true)
    expect(isComplete('weight', { kg: 50, reps: 0, done: false })).toBe(false)
    expect(isComplete('body', { reps: 8, done: false })).toBe(true)
    expect(isComplete('cardio', { km: 5, done: false })).toBe(false)
  })
  it('beschreibt Sätze', () => {
    expect(describeSet('weight', { kg: 62.5, reps: 8, done: true })).toBe('62,5 kg × 8')
    expect(describeSet('body', { reps: 8, kg: 10, done: true })).toBe('8 Wdh. + 10 kg')
    expect(describeSet('cardio', { min: 30, km: 5, done: true })).toBe('30 Min. · 5 km')
  })
})

describe('Datenübernahme', () => {
  it('Daten aus der ersten Version ohne Training laden weiter', () => {
    const { workouts: _w, ownExercises: _o, ...old } = emptyState()
    const s = parseState({ ...old, weights: [{ date: '2026-12-22', kg: 70 }] })
    expect(s.workouts).toEqual([])
    expect(s.ownExercises).toEqual([])
    expect(s.weights).toHaveLength(1)
  })
  it('prüft Trainings vollständig', () => {
    expect(parseState({ ...emptyState(), workouts: [w('1', '2026-12-10', [60])] }).workouts).toHaveLength(1)
    expect(() => parseState({ ...emptyState(), workouts: [w('1', '2026-13-10', [60])] })).toThrow()
    expect(() => parseState({ ...emptyState(), workouts: [w('1', '2026-12-10', [-5])] })).toThrow()
  })
})
