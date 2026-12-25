import { useState } from 'react'
import type { Targets } from '../core/types'
import { NumberField } from './components'
import { int } from './format'

export function GoalForm({ initial, submit, onSubmit }: { initial: Targets; submit: string; onSubmit: (t: Targets) => void }) {
  const [kcal, setKcal] = useState<number | null>(initial.kcal)
  const [p, setP] = useState<number | null>(initial.p)
  const [f, setF] = useState<number | null>(initial.f)
  const [c, setC] = useState<number | null>(initial.c)
  const ready = kcal !== null && p !== null && f !== null && c !== null
  const macros = ready ? 4 * p + 4 * c + 9 * f : 0
  return (
    <form className="stack" noValidate onSubmit={(e) => { e.preventDefault(); if (ready) onSubmit({ kcal, p, f, c }) }}>
      <NumberField label="Kalorien" unit="kcal" value={kcal} onChange={setKcal} min={1200} max={8000} />
      <div className="grid-3">
        <NumberField label="Protein" unit="g" value={p} onChange={setP} min={20} max={400} />
        <NumberField label="Kohlenh." unit="g" value={c} onChange={setC} min={0} max={1500} />
        <NumberField label="Fett" unit="g" value={f} onChange={setF} min={20} max={400} />
      </div>
      {ready && Math.abs(macros - kcal) > kcal * 0.05 && (
        <p className="note">Deine Makros ergeben zusammen {int(macros)} kcal, dein Kalorienziel ist {int(kcal)} kcal.</p>
      )}
      <button className="primary" disabled={!ready}>{submit}</button>
    </form>
  )
}
