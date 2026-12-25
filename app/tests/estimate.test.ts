import { describe, expect, it } from 'vitest'
import { copyPrompt, parseEstimate } from '../src/core/estimate'

const rice = { name: 'Reis', gramm: 200, kcal_100g: 130, protein_100g: 2.7, kohlenhydrate_100g: 28, fett_100g: 0.3 }
const json = (essen: unknown) => JSON.stringify({ essen, hinweis: 'Ölmenge unsicher.' })

describe('Foto-Schätzung lesen', () => {
  it('liest reines JSON, Codeblock und Text drumherum', () => {
    for (const t of [json([rice]), '```json\n' + json([rice]) + '\n```', 'Hier ist es:\n' + json([rice]) + '\nGuten Appetit!'])
      expect(parseEstimate(t)).toEqual({ items: [{ name: 'Reis', grams: 200, per100: { kcal: 130, p: 2.7, f: 0.3, c: 28 } }], hint: 'Ölmenge unsicher.' })
  })
  it('das Beispiel aus dem Prompt ist selbst gültig', () => {
    expect(parseEstimate(copyPrompt('').split('ohne weiteren Text:')[1]!).items).toHaveLength(1)
  })
  it('übernimmt die Zusatzangabe', () => expect(copyPrompt(' mit 2 EL Öl ')).toContain('Essen: mit 2 EL Öl'))
  it('meldet leere Fotos', () => expect(() => parseEstimate(json([]))).toThrow('kein Essen'))
  it.each(['', 'hallo', '{', '{"a":1}', '[]', json([{ ...rice, name: '' }])])('lehnt „%s" ab', (t) => expect(() => parseEstimate(t)).toThrow('lesbare'))
  it.each([{ gramm: 0 }, { gramm: '200' }, { kcal_100g: 2000 }, { fett_100g: -1 }, { protein_100g: null }])('lehnt unmögliche Werte ab: %o', (x) =>
    expect(() => parseEstimate(json([{ ...rice, ...x }]))).toThrow('unmögliche'))
})
