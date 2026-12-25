import type { Food } from './types'

/** Vereinheitlicht Schreibweisen, damit "Hähnchen", "Haehnchen" und "hahnchen" dasselbe finden. */
export function normalize(s: string): string {
  return s
    .toLowerCase()
    .replace(/ä|ae/g, 'a')
    .replace(/ö|oe/g, 'o')
    .replace(/ü|ue/g, 'u')
    .replace(/ß/g, 'ss')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, ' ')
    .trim()
}

interface Label {
  text: string
  words: string[]
  compact: string
  /** Teil vor dem ersten Komma: "Reis poliert, roh" → "reispoliert" */
  head: string
}

export interface Indexed {
  food: Food
  labels: Label[]
}

const squash = (s: string) => s.replaceAll(' ', '')

function label(raw: string): Label {
  const text = normalize(raw)
  return { text, words: text.split(' '), compact: squash(text), head: squash(normalize(raw.split(',')[0] ?? '')) }
}

export function buildIndex(foods: Food[]): Indexed[] {
  return foods.map((food) => ({
    food,
    labels: [food.name, ...(food.detail ? [food.detail] : []), ...(food.aliases ?? [])].map(label),
  }))
}

function match(l: Label, query: string, compact: string, tokens: string[]): number {
  if (l.compact === compact || l.head === compact) return 100
  if (l.text.startsWith(query + ' ')) return 85
  if (l.compact.startsWith(compact)) return 70
  if (tokens.every((t) => l.words.some((w) => w.startsWith(t)))) return 55
  if (tokens.every((t) => l.text.includes(t))) return 30
  return 0
}

/** Beste Treffer zuerst. Alltagslebensmittel und eigene stehen vor exotischen BLS-Einträgen. */
export function search(index: Indexed[], input: string, limit = 40): Food[] {
  const query = normalize(input)
  if (!query) return []
  const compact = squash(query)
  const tokens = query.split(' ')
  const hits: { food: Food; score: number }[] = []
  for (const { food, labels } of index) {
    let best = 0
    for (const l of labels) best = Math.max(best, match(l, query, compact, tokens))
    // Suchwörter dürfen sich auf Name und Zusatzwörter verteilen: "käse gouda"
    if (best < 50 && tokens.every((t) => labels.some((l) => l.words.some((w) => w.startsWith(t))))) best = 50
    if (best === 0) continue
    const bonus = food.own ? 30 : food.detail || food.portions ? 20 : 0
    hits.push({ food, score: best + bonus - Math.min(food.name.length, 60) / 6 })
  }
  return hits
    .sort((a, b) => b.score - a.score || a.food.name.localeCompare(b.food.name, 'de'))
    .slice(0, limit)
    .map((h) => h.food)
}
