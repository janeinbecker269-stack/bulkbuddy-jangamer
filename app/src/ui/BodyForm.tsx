import { useState } from 'react'
import { MIN_AGE } from '../core/nutrition'
import type { Activity, Pace, Profile, Sex } from '../core/types'
import { Choice, NumberField } from './components'

const SEX: { value: Sex; title: string }[] = [
  { value: 'm', title: 'Männlich' },
  { value: 'f', title: 'Weiblich' },
]
const ACTIVITY: { value: Activity; title: string; text: string }[] = [
  { value: 'low', title: 'Wenig', text: 'Meist sitzen, kaum Sport' },
  { value: 'medium', title: 'Mittel', text: 'Meist sitzen, 2 bis 3 Trainings pro Woche' },
  { value: 'high', title: 'Viel', text: 'Meist sitzen, 4 bis 6 Trainings, oder viel auf den Beinen' },
  { value: 'veryHigh', title: 'Sehr viel', text: 'Körperliche Arbeit plus Training' },
]
const PACE: { value: Pace; title: string; text: string }[] = [
  { value: 'calm', title: 'Kontrolliert zunehmen', text: '10 % über deinem Bedarf. Weniger Fett dabei' },
  { value: 'fast', title: 'Zügig zunehmen', text: '15 % über deinem Bedarf. Eher für Einsteiger' },
  { value: 'hold', title: 'Gewicht halten', text: 'Genau dein Bedarf' },
]

export function BodyForm({ initial, weight, year, submit, onSubmit }: {
  initial: Profile | null
  weight: number | null
  year: number
  submit: string
  onSubmit: (p: Profile, kg: number) => void
}) {
  const [sex, setSex] = useState<Sex>(initial?.sex ?? 'm')
  const [birthYear, setBirthYear] = useState<number | null>(initial?.birthYear ?? null)
  const [heightCm, setHeight] = useState<number | null>(initial?.heightCm ?? null)
  const [kg, setKg] = useState<number | null>(weight)
  const [activity, setActivity] = useState<Activity>(initial?.activity ?? 'medium')
  const [pace, setPace] = useState<Pace>(initial?.pace ?? 'calm')
  const ready = birthYear !== null && heightCm !== null && kg !== null

  return (
    <form
      className="stack"
      noValidate
      onSubmit={(e) => {
        e.preventDefault()
        if (ready) onSubmit({ sex, birthYear, heightCm, activity, pace }, kg)
      }}
    >
      <section className="card stack">
        <Choice label="Geschlecht (für die Formel)" value={sex} options={SEX} onChange={setSex} />
        <div className="grid-3">
          <NumberField label="Geburtsjahr" value={birthYear} onChange={(n) => setBirthYear(n !== null && Number.isInteger(n) ? n : null)} min={year - 90} max={year - MIN_AGE} />
          <NumberField label="Größe" unit="cm" value={heightCm} onChange={setHeight} min={120} max={230} />
          <NumberField label="Gewicht" unit="kg" value={kg} onChange={setKg} min={35} max={250} />
        </div>
      </section>
      <section className="card"><Choice label="Wie aktiv bist du?" value={activity} options={ACTIVITY} onChange={setActivity} /></section>
      <section className="card"><Choice label="Was ist dein Ziel?" value={pace} options={PACE} onChange={setPace} /></section>
      <button className="primary" disabled={!ready}>{submit}</button>
      {!ready && <p className="muted center">Bitte Geburtsjahr, Größe und Gewicht ausfüllen. Die Formel gilt nur für Erwachsene ab {MIN_AGE}.</p>}
    </form>
  )
}
