import { useState } from 'react'
import { plausibility } from '../core/product'
import type { Nutrients } from '../core/types'
import { NumberField } from './components'

export interface Draft { name: string; kcal: number | null; p: number | null; f: number | null; c: number | null }
export const emptyDraft: Draft = { name: '', kcal: null, p: null, f: null, c: null }

/** Eigenes Lebensmittel: Werte pro 100 g von der Packung abtippen oder prüfen. */
export function OwnFoodForm({ initial, submit, onSubmit }: { initial: Draft; submit: string; onSubmit: (name: string, per100: Nutrients) => void }) {
  const [d, setD] = useState(initial)
  const set = (k: 'kcal' | 'p' | 'f' | 'c') => (n: number | null) => setD((x) => ({ ...x, [k]: n }))
  const name = d.name.trim()
  const { kcal, p, f, c } = d
  const complete = kcal !== null && p !== null && f !== null && c !== null
  const warning = complete ? plausibility({ kcal, p, f, c }) : null
  return (
    <form className="stack" noValidate onSubmit={(e) => { e.preventDefault(); if (name && complete) onSubmit(name, { kcal, p, f, c }) }}>
      <div className="field">
        <label htmlFor="own-name">Name</label>
        <input id="own-name" value={d.name} maxLength={120} autoComplete="off" placeholder="z. B. Whey Schoko" onChange={(e) => setD({ ...d, name: e.target.value })} />
      </div>
      <p className="muted">Werte <b>pro 100 g</b>, wie sie auf der Packung stehen.</p>
      <div className="grid-2">
        <NumberField label="Kalorien" unit="kcal" value={kcal} onChange={set('kcal')} min={0} max={1000} />
        <NumberField label="Protein" unit="g" value={p} onChange={set('p')} min={0} max={100} />
        <NumberField label="Kohlenhydrate" unit="g" value={c} onChange={set('c')} min={0} max={100} />
        <NumberField label="Fett" unit="g" value={f} onChange={set('f')} min={0} max={100} />
      </div>
      {warning && <p className="note" role="alert">{warning}</p>}
      <button className="primary" disabled={!name || !complete}>{submit}</button>
    </form>
  )
}
