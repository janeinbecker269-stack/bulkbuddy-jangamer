/** Persönlicher API-Schlüssel für die direkte Foto-Schätzung.
 *  Liegt getrennt von den übrigen Daten und landet deshalb nie in einem Backup. */
const NAME = 'bulkbuddy-claude-key'

export function readKey(): string | null {
  try {
    return localStorage.getItem(NAME)
  } catch {
    return null
  }
}

export function writeKey(key: string | null): boolean {
  try {
    if (key === null) localStorage.removeItem(NAME)
    else localStorage.setItem(NAME, key)
    return true
  } catch {
    return false
  }
}

export const looksLikeKey = (s: string) => /^sk-ant-[\w-]{20,}$/.test(s)
