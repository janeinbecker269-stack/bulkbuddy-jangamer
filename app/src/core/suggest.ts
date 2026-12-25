import { forGrams, sum } from './nutrition'
import type { Food, Nutrients, Targets } from './types'

export type Tag = 'shake' | 'cold' | 'warm' | 'vegetarian' | 'vegan'

export interface Ingredient {
  code: string
  /** Sinnvoller Mengenbereich in Gramm und Schrittweite. */
  min: number
  max: number
  step: number
}

export interface MealIdea {
  id: string
  name: string
  hint: string
  tags: Tag[]
  items: Ingredient[]
}

export interface Suggestion {
  idea: MealIdea
  items: { food: Food; grams: number; nutrients: Nutrients }[]
  total: Targets
  cost: number
}

export type Plan =
  | { kind: 'done' }
  | { kind: 'open'; target: { kcal: number; p: number }; meals: number; proteinOnly: boolean }

const MAX_PER_MEAL = 1000

/** Zerlegt den offenen Rest in essbare Portionen: 2.400 kcal isst niemand auf einmal. */
export function planRest(goal: Targets, eaten: Targets): Plan {
  const kcal = goal.kcal - eaten.kcal
  const p = Math.max(0, goal.p - eaten.p)
  if (kcal < 75 && p < 8) return { kind: 'done' }
  // Kalorien (fast) voll, Protein fehlt noch: magere Proteinquellen mit etwa 6 kcal pro Gramm Protein.
  if (kcal < p * 6) return { kind: 'open', target: { kcal: Math.min(p, 60) * 6, p: Math.min(p, 60) }, meals: 1, proteinOnly: true }
  const meals = Math.ceil(kcal / MAX_PER_MEAL)
  return { kind: 'open', target: { kcal: kcal / meals, p: p / meals }, meals, proteinOnly: false }
}

/** Sucht für eine Mahlzeit die Grammzahlen, die Kalorien und Protein am besten treffen. */
export function fit(idea: MealIdea, foods: Map<string, Food>, target: { kcal: number; p: number }): Suggestion {
  const parts = idea.items.map((it) => {
    const food = foods.get(it.code)
    if (!food) throw new Error(`Unbekanntes Lebensmittel ${it.code} in ${idea.id}`)
    return { ...it, food, kcal: food.per100.kcal / 100, p: (food.per100.p ?? 0) / 100 }
  })
  const costOf = (g: number[]) => {
    let kcal = 0
    let p = 0
    let taste = 0
    parts.forEach((x, i) => {
      kcal += x.kcal * g[i]!
      p += x.p * g[i]!
      if (x.max > x.min) taste += ((g[i]! - (x.min + x.max) / 2) / (x.max - x.min)) ** 2
    })
    const kcalMiss = (kcal - target.kcal) / target.kcal
    const proteinMiss = Math.max(0, target.p - p) / Math.max(target.p, 15)
    // Geschmack zählt nur wenig: Er verhindert absurde Mischungen, wenn mehrere Lösungen passen.
    // Weit mehr Protein als nötig macht vor allem satt. Leicht benachteiligen.
    const proteinExcess = Math.max(0, p - 1.5 * target.p) / Math.max(target.p, 15)
    return kcalMiss ** 2 + 0.6 * proteinMiss ** 2 + 0.01 * Math.min(proteinExcess, 2) ** 2 + 0.003 * taste
  }
  const snap = (x: Ingredient, share: number) => x.min + Math.round(((x.max - x.min) * share) / x.step) * x.step

  let best: number[] = []
  let bestCost = Infinity
  for (const share of [0, 0.5, 1]) {
    const g = parts.map((x) => Math.min(x.max, snap(x, share)))
    let cost = costOf(g)
    for (let improved = true; improved; ) {
      improved = false
      parts.forEach((x, i) => {
        for (let v = x.min; v <= x.max; v += x.step) {
          const old = g[i]!
          g[i] = v
          const c = costOf(g)
          if (c < cost - 1e-9) {
            cost = c
            improved = true
          } else g[i] = old
        }
      })
    }
    if (cost < bestCost) {
      bestCost = cost
      best = [...g]
    }
  }
  const items = parts
    .map((x, i) => ({ food: x.food, grams: best[i]!, nutrients: forGrams(x.food.per100, best[i]!) }))
    .filter((x) => x.grams > 0)
  return { idea, items, total: sum(items.map((x) => x.nutrients)), cost: bestCost }
}

/** Die besten Vorschläge, nur solche, die das Ziel auch wirklich ungefähr treffen. */
export function suggest(
  ideas: MealIdea[],
  foods: Map<string, Food>,
  target: { kcal: number; p: number },
  tag: Tag | null,
  limit = 6,
): Suggestion[] {
  return ideas
    .filter((i) => !tag || i.tags.includes(tag))
    .map((i) => fit(i, foods, target))
    .filter((s) => Math.abs(s.total.kcal - target.kcal) <= Math.max(60, target.kcal * 0.15))
    .sort((a, b) => a.cost - b.cost)
    .slice(0, limit)
}
