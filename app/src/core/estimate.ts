import type { Nutrients } from './types'

/** Schätzung aus einem Foto. Die Antwort kommt von einer KI und wird deshalb
 *  vollständig geprüft, egal ob sie direkt geladen oder eingefügt wurde. */
export interface EstimatedItem {
  name: string
  grams: number
  per100: Nutrients
}
export interface Estimate {
  items: EstimatedItem[]
  hint: string
}

const FIELDS = ['gramm', 'kcal_100g', 'protein_100g', 'kohlenhydrate_100g', 'fett_100g'] as const

export const ESTIMATE_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['essen', 'hinweis'],
  properties: {
    essen: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['name', ...FIELDS],
        properties: { name: { type: 'string' }, ...Object.fromEntries(FIELDS.map((f) => [f, { type: 'number' }])) },
      },
    },
    hinweis: { type: 'string' },
  },
}

export function estimatePrompt(note: string): string {
  const extra = note.trim()
  return `Schätze die Nährwerte des Essens auf dem Foto für ein Ernährungstagebuch.
- Teile das Essen in seine Bestandteile auf, zum Beispiel Reis, Hähnchen, Soße. Fertige Gerichte wie Pizza oder Döner bleiben ein Eintrag.
- Schätze für jeden Bestandteil die essbare Menge in Gramm, so wie er auf dem Teller liegt (gegart, nicht roh). Nutze Teller, Besteck oder Hände als Größenvergleich.
- Gib die Nährwerte pro 100 g im gezeigten Zustand an. Berücksichtige wahrscheinliches Öl, Butter oder Dressing als eigenen Eintrag, wenn es ins Gewicht fällt.
- Schätze realistisch und weder absichtlich hoch noch niedrig.
- "hinweis": ein kurzer deutscher Satz, was an der Schätzung am unsichersten ist.
- Ist kein Essen zu sehen, gib eine leere Liste zurück.${extra ? `\nAngabe der Person zum Essen: ${extra}` : ''}`
}

/** Für den kostenlosen Weg über die Claude-App: Dort gibt es kein festes Format, also genau vorgeben. */
export function copyPrompt(note: string): string {
  return `${estimatePrompt(note)}

Antworte nur mit einem Codeblock, der genau dieses JSON enthält, ohne weiteren Text:
{"essen":[{"name":"Reis, gekocht","gramm":200,"kcal_100g":130,"protein_100g":2.7,"kohlenhydrate_100g":28,"fett_100g":0.3}],"hinweis":"…"}`
}

const isObj = (v: unknown): v is Record<string, unknown> => typeof v === 'object' && v !== null && !Array.isArray(v)
const LIMITS: Record<(typeof FIELDS)[number], [number, number]> = {
  gramm: [1, 5000], kcal_100g: [0, 905], protein_100g: [0, 100], kohlenhydrate_100g: [0, 100], fett_100g: [0, 100],
}

export function parseEstimate(text: string): Estimate {
  const unreadable = new Error('Das ist keine lesbare Schätzung. Kopiere die ganze Antwort mit den geschweiften Klammern.')
  let json: unknown
  try {
    json = JSON.parse(text.slice(text.indexOf('{'), text.lastIndexOf('}') + 1))
  } catch {
    throw unreadable
  }
  if (!isObj(json) || !Array.isArray(json.essen)) throw unreadable
  if (json.essen.length === 0) throw new Error('Auf dem Foto wurde kein Essen erkannt.')
  const items = json.essen.slice(0, 30).map((raw): EstimatedItem => {
    if (!isObj(raw) || typeof raw.name !== 'string' || !raw.name.trim()) throw unreadable
    const value = (f: (typeof FIELDS)[number]) => {
      const v = raw[f]
      const [min, max] = LIMITS[f]
      if (typeof v !== 'number' || !(v >= min && v <= max)) throw new Error('Die Schätzung enthält unmögliche Werte. Bitte noch mal versuchen.')
      return v
    }
    return {
      name: raw.name.trim().slice(0, 120),
      grams: Math.round(value('gramm')),
      per100: { kcal: value('kcal_100g'), p: value('protein_100g'), f: value('fett_100g'), c: value('kohlenhydrate_100g') },
    }
  })
  return { items, hint: typeof json.hinweis === 'string' ? json.hinweis.trim().slice(0, 300) : '' }
}
