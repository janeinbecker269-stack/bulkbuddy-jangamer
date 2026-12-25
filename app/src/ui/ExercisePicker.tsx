import { useMemo, useState } from 'react'
import { findExercises } from '../core/training'
import { MUSCLES, type Exercise, type Kind, type Muscle } from '../core/types'
import { exercises } from '../data/exercises'
import { newId, update, useAppState } from '../store'
import { Chips, Choice, Icon, Sheet } from './components'

const KIND_OPTIONS: { value: Kind; title: string; text: string }[] = [
  { value: 'weight', title: 'Gewicht', text: 'kg und Wiederholungen' },
  { value: 'body', title: 'Körpergewicht', text: 'Wiederholungen, Zusatzgewicht möglich' },
  { value: 'time', title: 'Halten', text: 'Sekunden' },
  { value: 'cardio', title: 'Ausdauer', text: 'Minuten und Kilometer' },
]

export function ExercisePicker({ onPick, onClose }: { onPick: (e: Exercise) => void; onClose: () => void }) {
  const { ownExercises, workouts } = useAppState()
  const [query, setQuery] = useState('')
  const [muscle, setMuscle] = useState<Muscle | 'all'>('all')
  const [creating, setCreating] = useState(false)
  const everything = useMemo(() => [...ownExercises.map((e) => ({ ...e, own: true })), ...exercises], [ownExercises])
  const found = useMemo(() => findExercises(everything, query, muscle === 'all' ? null : muscle), [everything, query, muscle])
  // Ohne Suche stehen die Übungen oben, die man zuletzt gemacht hat.
  const recent = useMemo(() => {
    const ids = new Set(workouts.toReversed().flatMap((w) => w.exercises.map((e) => e.exerciseId)))
    return [...ids].flatMap((id) => everything.find((e) => e.id === id) ?? []).slice(0, 8)
  }, [workouts, everything])
  const browsing = query.trim() === '' && muscle === 'all'

  const row = (e: Exercise) => (
    <li key={e.id}>
      <button onClick={() => onPick(e)}>
        <span><b>{e.name}</b><small>{[e.muscle, e.equipment, e.own && 'eigene'].filter(Boolean).join(' · ')}</small></span>
        <Icon name="plus" size={18} />
      </button>
    </li>
  )

  if (creating) return <CreateExercise initialName={query.trim()} initialMuscle={muscle === 'all' ? 'Brust' : muscle} onBack={() => setCreating(false)} onClose={onClose} onCreate={onPick} />

  return (
    <Sheet title="Übung wählen" onClose={onClose} key="pick">
      <div className="search">
        <Icon name="search" size={20} />
        <input type="search" enterKeyHint="search" autoComplete="off" autoCorrect="off" aria-label="Übung suchen" placeholder="Übung suchen" value={query} onChange={(e) => setQuery(e.target.value)} />
      </div>
      <Chips scroll label="Muskelgruppe" value={muscle} options={[['all', 'Alle'] as const, ...MUSCLES.map((m) => [m, m] as const)]} onChange={setMuscle} />
      {browsing && recent.length > 0 && (
        <>
          <h3 className="list-title">Zuletzt gemacht</h3>
          <ul className="rows card">{recent.map(row)}</ul>
          <h3 className="list-title">Alle Übungen</h3>
        </>
      )}
      {found.length > 0 ? <ul className="rows card">{found.map(row)}</ul> : <p className="empty">Keine passende Übung gefunden. Leg sie einfach selbst an.</p>}
      <button className="soft" onClick={() => setCreating(true)}>Eigene Übung anlegen</button>
    </Sheet>
  )
}

function CreateExercise({ initialName, initialMuscle, onCreate, onBack, onClose }: {
  initialName: string
  initialMuscle: Muscle
  onCreate: (e: Exercise) => void
  onBack: () => void
  onClose: () => void
}) {
  const [name, setName] = useState(initialName)
  const [muscle, setMuscle] = useState<Muscle>(initialMuscle)
  const [kind, setKind] = useState<Kind>('weight')
  return (
    <Sheet title="Eigene Übung" onClose={onClose} onBack={onBack} key="create">
      <form className="stack" onSubmit={(e) => {
        e.preventDefault()
        if (!name.trim()) return
        const exercise: Exercise = { id: `own-${newId()}`, name: name.trim(), muscle, kind }
        update((s) => ({ ...s, ownExercises: [...s.ownExercises, exercise] }))
        onCreate(exercise)
      }}>
        <div className="field">
          <label htmlFor="ex-name">Name</label>
          <input id="ex-name" value={name} maxLength={80} autoComplete="off" onChange={(e) => setName(e.target.value)} />
        </div>
        <div className="field">
          <label htmlFor="ex-muscle">Muskelgruppe</label>
          <select id="ex-muscle" value={muscle} onChange={(e) => setMuscle(e.target.value as Muscle)}>{MUSCLES.map((m) => <option key={m}>{m}</option>)}</select>
        </div>
        <Choice label="Was trägst du pro Satz ein?" value={kind} options={KIND_OPTIONS} onChange={setKind} />
        <button className="primary" disabled={!name.trim()}>Anlegen und hinzufügen</button>
      </form>
    </Sheet>
  )
}
