import type { Food } from '../core/types'
import catalog from './catalog.json'
import { everyday } from './everyday'

type Row = [code: string, name: string, kcal: number, p: number | null, f: number | null, c: number | null]

const known = new Map(everyday.map((e) => [e.code, e]))

export const foods: Food[] = (catalog as Row[]).map(([id, blsName, kcal, p, f, c]) => {
  const e = known.get(id)
  const per100 = { kcal, p, f, c }
  return e ? { id, name: e.name, detail: blsName, aliases: e.aliases, portions: e.portions, per100 } : { id, name: blsName, per100 }
})

export const foodById = new Map(foods.map((f) => [f.id, f]))
