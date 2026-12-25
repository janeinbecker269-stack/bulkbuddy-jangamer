import { lazy, Suspense, useDeferredValue, useMemo, useState } from 'react'
import { buildIndex, search } from '../core/search'
import type { Entry, Food, Meal, OwnFood } from '../core/types'
import { foodById, foods } from '../data/foods'
import { newId, update, useAppState } from '../store'
import { AmountForm } from './AmountForm'
import { Icon, Sheet } from './components'
import { summary } from './format'
import { emptyDraft, OwnFoodForm, type Draft } from './OwnFoodForm'
import { PhotoScan } from './PhotoScan'
import { useToast } from './toast'

const Scanner = lazy(() => import('./Scanner'))
const catalogIndex = buildIndex(foods)
const asFood = (o: OwnFood): Food => ({ id: o.id, name: o.name, per100: o.per100, own: true })

type View =
  | { kind: 'search' }
  | { kind: 'amount'; food: Food }
  | { kind: 'scan' }
  | { kind: 'photo' }
  | { kind: 'own'; draft: Draft; barcode?: string; fromOff?: boolean; info?: string }

/** Vorauswahl: die erste „richtige“ Portion, nicht der einzelne Esslöffel Haferflocken. */
const usualGrams = (food: Food) => (food.portions?.find((p) => p.grams >= 40) ?? food.portions?.at(-1))?.grams ?? 100

/** Zuletzt gegessene Lebensmittel, jedes nur einmal, mit der letzten Menge. */
function recents(entries: Entry[], own: Food[]) {
  const seen = new Map<string, { food: Food; grams: number }>()
  for (const e of entries.toReversed()) {
    if (seen.size >= 15) break
    if (seen.has(e.foodId)) continue
    const food = foodById.get(e.foodId) ?? own.find((o) => o.id === e.foodId)
    if (food) seen.set(e.foodId, { food, grams: e.grams })
  }
  return [...seen.values()]
}

export function AddFood({ day, meal, onClose }: { day: string; meal: Meal; onClose: () => void }) {
  const state = useAppState()
  const toast = useToast()
  const [view, setView] = useState<View>({ kind: 'search' })
  const [query, setQuery] = useState('')
  const deferred = useDeferredValue(query)
  const own = useMemo(() => state.ownFoods.map(asFood), [state.ownFoods])
  const index = useMemo(() => [...buildIndex(own), ...catalogIndex], [own])
  const results = useMemo(() => search(index, deferred), [index, deferred])
  const recent = useMemo(() => recents(state.entries, own), [state.entries, own])
  const lastGrams = (id: string) => recent.find((r) => r.food.id === id)?.grams
  const toSearch = () => setView({ kind: 'search' })

  const row = (food: Food) => (
    <li key={food.id}>
      <button onClick={() => setView({ kind: 'amount', food })}>
        <span>
          <b>{food.name}</b>
          <small>{summary(food.per100)} pro 100 g{food.own ? ' · eigenes' : ''}</small>
        </span>
        <Icon name="next" size={18} />
      </button>
    </li>
  )

  if (view.kind === 'amount') {
    const { food } = view
    return (
      <Sheet title="Menge" onClose={onClose} onBack={toSearch} key="amount">
        <AmountForm
          name={food.name}
          foodId={food.id}
          per100={food.per100}
          grams={lastGrams(food.id) ?? usualGrams(food)}
          meal={meal}
          submit="Eintragen"
          onSubmit={({ grams, meal, nutrients }) => {
            update((s) => ({ ...s, entries: [...s.entries, { id: newId(), date: day, meal, foodId: food.id, name: food.name, grams, nutrients }] }))
            toast({ text: `${food.name} eingetragen` })
            onClose()
          }}
        />
      </Sheet>
    )
  }

  if (view.kind === 'own') {
    return (
      <Sheet title={view.barcode ? 'Werte prüfen' : 'Eigenes Lebensmittel'} onClose={onClose} onBack={toSearch} key="own">
        {view.info && <p className="note">{view.info}</p>}
        <OwnFoodForm
          initial={view.draft}
          submit="Speichern und Menge wählen"
          onSubmit={(name, per100) => {
            const food: OwnFood = { id: `own-${newId()}`, name, per100 }
            if (view.barcode) food.barcode = view.barcode
            if (view.fromOff) food.fromOpenFoodFacts = true
            update((s) => ({ ...s, ownFoods: [...s.ownFoods, food] }))
            setView({ kind: 'amount', food: asFood(food) })
          }}
        />
        {view.fromOff && <p className="muted">Vorausgefüllt aus Open Food Facts, einer freien Datenbank (Lizenz ODbL). Dort trägt jeder ein, Fehler kommen vor.</p>}
      </Sheet>
    )
  }

  if (view.kind === 'photo') {
    return (
      <Sheet title="Kalorien per Foto" onClose={onClose} onBack={toSearch} key="photo">
        <PhotoScan meal={meal} onSave={(items, meal) => {
          const entries = items.map((x): Entry => ({ ...x, id: newId(), date: day, meal, foodId: 'estimate', estimated: true }))
          update((s) => ({ ...s, entries: [...s.entries, ...entries] }))
          toast({ text: entries.length === 1 ? `${entries[0]!.name} eingetragen` : `${entries.length} Lebensmittel eingetragen` })
          onClose()
        }} />
      </Sheet>
    )
  }

  if (view.kind === 'scan') {
    return (
      <Sheet title="Barcode scannen" onClose={onClose} onBack={toSearch} key="scan">
        <Suspense fallback={<p className="muted center">Kamera wird geladen …</p>}>
          <Scanner
            knownFood={(code) => state.ownFoods.find((o) => o.barcode === code)}
            onKnown={(o) => setView({ kind: 'amount', food: asFood(o) })}
            onProduct={(barcode, product) =>
              setView(
                product
                  ? { kind: 'own', barcode, fromOff: true, draft: product, info: 'Vergleiche die Werte kurz mit der Packung. Beim nächsten Scan ist das Produkt sofort da.' }
                  : { kind: 'own', barcode, draft: emptyDraft, info: 'Dieses Produkt ist noch nicht bekannt. Tippe die Werte einmal ab, dann ist es beim nächsten Scan sofort da.' },
              )
            }
          />
        </Suspense>
      </Sheet>
    )
  }

  const searching = query.trim() !== ''
  return (
    <Sheet title="Hinzufügen" onClose={onClose} key="search">
      <div className="search">
        <Icon name="search" size={20} />
        <input type="search" autoFocus enterKeyHint="search" autoComplete="off" autoCorrect="off" aria-label="Lebensmittel suchen" placeholder="Lebensmittel suchen" value={query} onChange={(e) => setQuery(e.target.value)} />
      </div>
      <div className="tiles">
        <button className="soft" onClick={() => setView({ kind: 'photo' })}><Icon name="camera" /> Foto</button>
        <button className="soft" onClick={() => setView({ kind: 'scan' })}><Icon name="barcode" /> Barcode</button>
        <button className="soft" onClick={() => setView({ kind: 'own', draft: { ...emptyDraft, name: query.trim() } })}><Icon name="plus" /> Eigenes</button>
      </div>
      {searching ? (
        results.length > 0 ? (
          <ul className="rows card">{results.map(row)}</ul>
        ) : (
          <p className="empty">Nichts zu „{query.trim()}“ gefunden. Scanne den Barcode oder leg es als eigenes Lebensmittel an.</p>
        )
      ) : recent.length > 0 ? (
        <>
          <h3 className="list-title">Zuletzt gegessen</h3>
          <ul className="rows card">{recent.map((r) => row(r.food))}</ul>
        </>
      ) : (
        <p className="empty">Such zum Beispiel nach „Haferflocken“ oder „Magerquark“. Was du einträgst, erscheint künftig hier.</p>
      )}
    </Sheet>
  )
}
