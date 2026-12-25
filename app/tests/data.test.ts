import { describe, expect, it } from 'vitest'
import { foodById, foods } from '../src/data/foods'
import { everyday } from '../src/data/everyday'
import { ideas } from '../src/data/ideas'
import { buildIndex, normalize, search } from '../src/core/search'
import { fit, planRest, suggest } from '../src/core/suggest'

const index = buildIndex(foods)
const first = (q: string) => search(index, q)[0]?.name

describe('Lebensmittelkatalog', () => {
  it('ist vollständig und eindeutig', () => {
    expect(foods.length).toBe(7140)
    expect(foodById.size).toBe(7140)
  })
  it('stimmt mit Stichproben aus der BLS-Datei überein', () => {
    expect(foodById.get('C133000')!.per100).toEqual({ kcal: 348, p: 13.2, f: 6.7, c: 53.3 })
    expect(foodById.get('F503100')!.per100).toEqual({ kcal: 79, p: 1.3, f: 0.4, c: 15.9 })
  })
  it('hat nur plausible Werte', () => {
    for (const { name, per100: n } of foods) {
      expect(n.kcal, name).toBeGreaterThanOrEqual(0)
      expect(n.kcal, name).toBeLessThanOrEqual(905)
      expect((n.p ?? 0) + (n.f ?? 0) + (n.c ?? 0), name).toBeLessThanOrEqual(103)
    }
  })
  it('jeder Alltagsname zeigt auf ein echtes Lebensmittel und kommt nur einmal vor', () => {
    for (const e of everyday) expect(foodById.has(e.code), `${e.code} ${e.name}`).toBe(true)
    expect(new Set(everyday.map((e) => e.code)).size).toBe(everyday.length)
    expect(new Set(everyday.map((e) => e.name)).size).toBe(everyday.length)
    for (const e of everyday) for (const p of e.portions) expect(p.grams, e.name).toBeGreaterThan(0)
  })
})

describe('Suche', () => {
  it.each([
    ['haferflocken', 'Haferflocken'], ['hafe', 'Haferflocken'], ['banane', 'Banane'], ['milch', 'Vollmilch 3,5 %'],
    ['magerquark', 'Magerquark'], ['brokkoli', 'Brokkoli, gekocht'], ['broccoli', 'Brokkoli, gekocht'], ['skyr', 'Skyr'],
    ['nutella', 'Nuss-Nougat-Creme'], ['hüttenkäse', 'Hüttenkäse'], ['olivenöl', 'Olivenöl'], ['apfel', 'Apfel'], ['honig', 'Honig'],
    ['lachs', 'Lachs, roh'], ['whisky', 'Whisky/Whiskey'], ['tofu', 'Tofu'], ['butter', 'Butter'], ['käse gouda', 'Gouda'],
  ])('%s → %s', (q, name) => expect(first(q)).toBe(name))
  it('ist tolerant bei Umlauten', () => {
    expect(normalize('Hähnchen')).toBe(normalize('Haehnchen'))
    expect(first('hahnchenbrust')).toMatch(/^Hähnchenbrust/)
    expect(first('Haehnchenbrust')).toMatch(/^Hähnchenbrust/)
  })
  it('leer oder Unsinn liefert nichts', () => {
    expect(search(index, '  ')).toEqual([])
    expect(search(index, '!!!')).toEqual([])
    expect(search(index, 'xyzxyz')).toEqual([])
  })
  it('eigene Lebensmittel stehen oben', () => {
    const own = { id: 'own-1', name: 'Skyr Vanille', per100: { kcal: 70, p: 9, f: 0, c: 8 }, own: true }
    expect(search(buildIndex([...foods, own]), 'skyr v')[0]).toBe(own)
  })
})

describe('Was fehlt mir noch?', () => {
  const goal = { kcal: 3000, p: 130, f: 65, c: 470 }
  const eaten = (kcal: number, p: number) => ({ kcal, p, f: 0, c: 0 })
  it('teilt große Lücken auf mehrere Mahlzeiten auf', () => {
    expect(planRest(goal, eaten(0, 0))).toMatchObject({ kind: 'open', meals: 3, target: { kcal: 1000 } })
    expect(planRest(goal, eaten(2150, 90))).toMatchObject({ meals: 1, target: { kcal: 850, p: 40 }, proteinOnly: false })
  })
  it('erkennt fertig und „nur noch Protein"', () => {
    expect(planRest(goal, eaten(2990, 128))).toEqual({ kind: 'done' })
    expect(planRest(goal, eaten(3500, 150))).toEqual({ kind: 'done' })
    expect(planRest(goal, eaten(3000, 100))).toMatchObject({ proteinOnly: true, target: { kcal: 180, p: 30 } })
  })
  it('jede Idee ist baubar und bleibt in ihren Grenzen', () => {
    for (const idea of ideas) {
      const s = fit(idea, foodById, { kcal: 700, p: 35 })
      for (const it of s.items) {
        const limit = idea.items.find((x) => x.code === it.food.id)!
        expect(it.grams).toBeGreaterThanOrEqual(limit.min)
        expect(it.grams).toBeLessThanOrEqual(limit.max)
      }
      for (const x of idea.items) expect((x.max - x.min) % x.step, `${idea.id} ${x.code}`).toBe(0)
    }
  })
  it('das Beispiel „850 kcal und 40 g Protein" wird gut getroffen', () => {
    const [best] = suggest(ideas, foodById, { kcal: 850, p: 40 }, null)
    expect(Math.abs(best!.total.kcal - 850)).toBeLessThan(45)
    expect(best!.total.p).toBeGreaterThanOrEqual(36)
  })
  it('findet für jede übliche Lücke etwas, auch vegan', () => {
    for (let kcal = 200; kcal <= 1000; kcal += 50)
      for (const tag of [null, 'vegetarian', 'vegan'] as const)
        expect(suggest(ideas, foodById, { kcal, p: kcal * 0.045 }, tag).length, `${kcal} ${tag}`).toBeGreaterThan(0)
  })
  it('vegan und vegetarisch sind richtig markiert', () => {
    const animal = /^[MTUVWE]/ // BLS-Gruppen: Milch, Fisch, Fleisch, Geflügel, Wurst, Ei/Nudeln
    for (const idea of ideas.filter((x) => x.tags.includes('vegan'))) {
      expect(idea.tags).toContain('vegetarian')
      for (const x of idea.items) expect(x.code, idea.id).not.toMatch(animal)
    }
    for (const idea of ideas.filter((x) => x.tags.includes('vegetarian'))) for (const x of idea.items) expect(x.code, idea.id).not.toMatch(/^[TUVW]/)
  })
})
