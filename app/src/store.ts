import { useSyncExternalStore } from 'react'
import { parseState } from './core/backup'
import { emptyState, type State } from './core/types'

/** Speicherung: Der ganze Zustand liegt als ein Datensatz in der IndexedDB dieses Geräts.
 *  Jede Änderung wird sofort geschrieben. Nichts verlässt das Gerät. */

export type Status =
  | { kind: 'loading' }
  | { kind: 'ready' }
  /** Browser erlaubt kein Speichern (z. B. privater Modus). App läuft, vergisst aber alles. */
  | { kind: 'memory' }
  /** Speichern ist fehlgeschlagen, z. B. weil das Gerät voll ist. */
  | { kind: 'saveFailed' }
  /** Gespeicherte Daten sind nicht lesbar. Sie werden nicht überschrieben. */
  | { kind: 'corrupt'; raw: string }

let state: State = emptyState()
let status: Status = { kind: 'loading' }
let db: IDBDatabase | null = null
const listeners = new Set<() => void>()
const channel = typeof BroadcastChannel === 'undefined' ? null : new BroadcastChannel('bulkbuddy')

const notify = () => listeners.forEach((l) => l())
const subscribe = (l: () => void) => {
  listeners.add(l)
  return () => void listeners.delete(l)
}

export const useAppState = () => useSyncExternalStore(subscribe, () => state)
export const useStatus = () => useSyncExternalStore(subscribe, () => status)

function setStatus(next: Status) {
  status = next
  notify()
}

function open(): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open('bulkbuddy', 1)
    req.onupgradeneeded = () => req.result.createObjectStore('kv')
    req.onsuccess = () => resolve(req.result)
    req.onerror = () => reject(req.error)
    req.onblocked = () => reject(new Error('blocked'))
  })
}

function read(database: IDBDatabase): Promise<unknown> {
  return new Promise((resolve, reject) => {
    const req = database.transaction('kv').objectStore('kv').get('state')
    req.onsuccess = () => resolve(req.result)
    req.onerror = () => reject(req.error)
  })
}

function write(database: IDBDatabase, value: State): Promise<void> {
  return new Promise((resolve, reject) => {
    const tx = database.transaction('kv', 'readwrite')
    tx.objectStore('kv').put(value, 'state')
    tx.oncomplete = () => resolve()
    tx.onerror = () => reject(tx.error)
    tx.onabort = () => reject(tx.error)
  })
}

async function load(database: IDBDatabase) {
  const raw = await read(database)
  if (raw === undefined) return setStatus({ kind: 'ready' })
  try {
    state = parseState(raw)
    setStatus({ kind: 'ready' })
  } catch {
    setStatus({ kind: 'corrupt', raw: JSON.stringify(raw) })
  }
}

export async function init() {
  try {
    db = await open()
    await load(db)
  } catch {
    db = null
    return setStatus({ kind: 'memory' })
  }
  // Bittet den Browser, die Daten bei Speicherknappheit nicht zu löschen.
  navigator.storage?.persist?.().catch(() => {})
}

// Ist die App zweimal offen, übernimmt das andere Fenster die Änderung.
channel?.addEventListener('message', () => {
  if (db) void load(db).catch(() => {})
})

/** Einziger Weg, Daten zu ändern. */
export function update(change: (s: State) => State) {
  if (status.kind === 'corrupt' || status.kind === 'loading') return
  state = change(state)
  notify()
  if (!db) return
  write(db, state).then(
    () => {
      channel?.postMessage('changed')
      if (status.kind === 'saveFailed') setStatus({ kind: 'ready' })
    },
    () => setStatus({ kind: 'saveFailed' }),
  )
}

/** Ersetzt alles, z. B. beim Einspielen eines Backups oder beim Löschen. */
export function replaceAll(next: State) {
  if (status.kind === 'corrupt') status = { kind: db ? 'ready' : 'memory' }
  update(() => next)
}

export const newId = () => crypto.randomUUID?.() ?? `${Date.now()}-${Math.random().toString(36).slice(2)}`
