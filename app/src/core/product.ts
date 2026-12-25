import type { Nutrients } from './types'

/** Prüfziffer von EAN-8, UPC-A, EAN-13 und GTIN-14. Fängt Lesefehler der Kamera ab. */
export function isValidBarcode(code: string): boolean {
  if (!/^(\d{8}|\d{12}|\d{13}|\d{14})$/.test(code)) return false
  const digits = [...code].map(Number).reverse()
  const total = digits.slice(1).reduce((s, d, i) => s + d * (i % 2 === 0 ? 3 : 1), 0)
  return (10 - (total % 10)) % 10 === digits[0]
}

/** Prüft Nährwerte pro 100 g auf offensichtliche Fehler. Liefert eine Warnung oder null. */
export function plausibility(n: Nutrients): string | null {
  const p = n.p ?? 0
  const f = n.f ?? 0
  const c = n.c ?? 0
  if (n.kcal > 905) return 'Mehr als 900 kcal pro 100 g gibt es nicht. Bitte prüfe, ob kJ statt kcal eingetragen ist.'
  if (p + f + c > 101) return 'Protein, Fett und Kohlenhydrate ergeben zusammen mehr als 100 g.'
  const fromMacros = 4 * p + 4 * c + 9 * f
  const complete = n.p !== null && n.f !== null && n.c !== null
  // Nach unten streng, nach oben großzügig: Alkohol und Ballaststoffe liefern zusätzliche Kalorien.
  if (fromMacros - n.kcal > Math.max(25, n.kcal * 0.2)) return 'Die Kalorien passen nicht zu den Makros. Bitte mit der Packung vergleichen.'
  if (complete && n.kcal - fromMacros > Math.max(60, n.kcal * 0.35)) return 'Die Kalorien passen nicht zu den Makros. Bitte mit der Packung vergleichen.'
  return null
}

export interface Product {
  name: string
  kcal: number | null
  p: number | null
  f: number | null
  c: number | null
}

const KJ_PER_KCAL = 4.184

/** Liest die Antwort von Open Food Facts. Fehlende Werte bleiben null, nichts wird geraten. */
export function parseProduct(json: unknown): Product | null {
  const product = (json as { product?: Record<string, unknown> } | null)?.product
  if (!product || typeof product !== 'object') return null
  const n = (typeof product.nutriments === 'object' && product.nutriments ? product.nutriments : {}) as Record<string, unknown>
  const read = (key: string, max: number) => {
    const raw = n[key]
    const v = typeof raw === 'string' && raw.trim() ? Number(raw) : raw
    return typeof v === 'number' && Number.isFinite(v) && v >= 0 && v <= max ? Math.round(v * 10) / 10 : null
  }
  const kj = read('energy-kj_100g', 4000) ?? read('energy_100g', 4000)
  const text = (k: string) => (typeof product[k] === 'string' ? (product[k] as string).trim() : '')
  const title = text('product_name_de') || text('product_name')
  const brand = text('brands').split(',')[0]!.trim()
  const name = brand && !title.toLowerCase().includes(brand.toLowerCase()) ? `${title} (${brand})` : title
  return {
    name: title ? name.slice(0, 120) : '',
    kcal: read('energy-kcal_100g', 1000) ?? (kj === null ? null : Math.round(kj / KJ_PER_KCAL)),
    p: read('proteins_100g', 100),
    f: read('fat_100g', 100),
    c: read('carbohydrates_100g', 100),
  }
}
