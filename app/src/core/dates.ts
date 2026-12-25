/** Tage werden als "JJJJ-MM-TT" in Ortszeit gespeichert. Nie toISOString()
 *  verwenden: Das rechnet in UTC um und verschiebt Einträge nach Mitternacht. */
export function isoDay(d: Date): string {
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

export const today = () => isoDay(new Date())

export function addDays(day: string, n: number): string {
  const [y, m, d] = day.split('-').map(Number) as [number, number, number]
  return isoDay(new Date(y, m - 1, d + n))
}

/** Fortlaufende Tagesnummer, unabhängig von Sommer- und Winterzeit. */
export function dayNumber(day: string): number {
  const [y, m, d] = day.split('-').map(Number) as [number, number, number]
  return Date.UTC(y, m - 1, d) / 86_400_000
}

export function isValidDay(s: unknown): s is string {
  return typeof s === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(s) && addDays(s, 0) === s
}

export function formatDay(day: string, now = today()): string {
  if (day === now) return 'Heute'
  if (day === addDays(now, -1)) return 'Gestern'
  if (day === addDays(now, 1)) return 'Morgen'
  const [y, m, d] = day.split('-').map(Number) as [number, number, number]
  return new Date(y, m - 1, d).toLocaleDateString('de-DE', { weekday: 'short', day: 'numeric', month: 'short' })
}

export function shortDay(day: string): string {
  const [, m, d] = day.split('-').map(Number) as [number, number, number]
  return `${d}.${m}.`
}
