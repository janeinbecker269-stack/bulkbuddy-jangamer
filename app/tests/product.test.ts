import { describe, expect, it } from 'vitest'
import { isValidBarcode, parseProduct, plausibility } from '../src/core/product'

describe('Barcode', () => {
  it('prüft die Prüfziffer', () => {
    expect(isValidBarcode('3017620422003')).toBe(true)
    expect(isValidBarcode('3017620422004')).toBe(false)
    expect(isValidBarcode('96385074')).toBe(true) // EAN-8
    expect(isValidBarcode('036000291452')).toBe(true) // UPC-A
    for (const bad of ['', '123', 'abcdefgh', '30176204220033333']) expect(isValidBarcode(bad)).toBe(false)
  })
})

describe('Open Food Facts', () => {
  it('liest Werte pro 100 g', () => {
    const json = { product: { product_name: 'Nutella', brands: 'Ferrero, Nutella', nutriments: { 'energy-kcal_100g': 539, proteins_100g: 6.3, fat_100g: 30.9, carbohydrates_100g: 57.5 } } }
    expect(parseProduct(json)).toEqual({ name: 'Nutella (Ferrero)', kcal: 539, p: 6.3, f: 30.9, c: 57.5 })
  })
  it('rechnet kJ um, wenn kcal fehlt, und rät sonst nichts', () => {
    expect(parseProduct({ product: { product_name: 'X', nutriments: { energy_100g: 1000 } } })).toEqual({ name: 'X', kcal: 239, p: null, f: null, c: null })
    expect(parseProduct({ product: {} })).toEqual({ name: '', kcal: null, p: null, f: null, c: null })
    expect(parseProduct({ product: { nutriments: { proteins_100g: 'viel', fat_100g: -3, carbohydrates_100g: '12.5' } } })).toMatchObject({ p: null, f: null, c: 12.5 })
  })
  it('kommt mit Müll zurecht', () => {
    for (const x of [null, undefined, 'x', 5, [], {}]) expect(parseProduct(x)).toBeNull()
  })
})

describe('Plausibilität', () => {
  it('lässt echte Lebensmittel durch', () => {
    expect(plausibility({ kcal: 539, p: 6.3, f: 30.9, c: 57.5 })).toBeNull()
    expect(plausibility({ kcal: 380, p: 75, f: 6, c: 7 })).toBeNull()
    expect(plausibility({ kcal: 900, p: 0, f: 100, c: 0 })).toBeNull()
    expect(plausibility({ kcal: 41, p: 0, f: 0, c: 10.3 })).toBeNull()
  })
  it('findet Tippfehler und kJ-Verwechslung', () => {
    expect(plausibility({ kcal: 2252, p: 6, f: 31, c: 57 })).toMatch(/kJ/)
    expect(plausibility({ kcal: 400, p: 60, f: 30, c: 30 })).toMatch(/100 g/)
    expect(plausibility({ kcal: 100, p: 30, f: 20, c: 10 })).toMatch(/Makros/)
    expect(plausibility({ kcal: 800, p: 10, f: 5, c: 20 })).toMatch(/Makros/)
  })
})
