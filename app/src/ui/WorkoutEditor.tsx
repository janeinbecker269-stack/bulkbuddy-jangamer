import { useEffect, useState } from 'react'
import { formatDay } from '../core/dates'
import { addExercise, describeSet, FIELDS, historyOf, isComplete } from '../core/training'
import type { Kind, SetField, Workout, WorkoutExercise, WorkoutSet } from '../core/types'
import { useAppState } from '../store'
import { Icon } from './components'
import { ExerciseHistory } from './ExerciseHistory'
import { ExercisePicker } from './ExercisePicker'
import { parseNumber } from './format'

export function WorkoutEditor({ workout, now, onChange }: { workout: Workout; now: string; onChange: (w: Workout) => void }) {
  const { workouts } = useAppState()
  const [picking, setPicking] = useState(false)
  const [history, setHistory] = useState<WorkoutExercise | null>(null)
  const others = workouts.filter((w) => w.id !== workout.id && w.date <= workout.date)
  const setExercise = (i: number, e: WorkoutExercise | null) =>
    onChange({ ...workout, exercises: e ? workout.exercises.map((o, j) => (j === i ? e : o)) : workout.exercises.filter((_, j) => j !== i) })

  return (
    <>
      <section className="card grid-2">
        <div className="field">
          <label htmlFor={`n-${workout.id}`}>Name</label>
          <input id={`n-${workout.id}`} defaultValue={workout.name} maxLength={60} autoComplete="off" placeholder="z. B. Push" onChange={(e) => onChange({ ...workout, name: e.target.value.trim() || 'Training' })} />
        </div>
        <div className="field">
          <label htmlFor={`d-${workout.id}`}>Tag</label>
          <input id={`d-${workout.id}`} type="date" max={now} value={workout.date} onChange={(e) => e.target.value && e.target.value <= now && onChange({ ...workout, date: e.target.value })} />
        </div>
      </section>

      {workout.exercises.map((e, i) => (
        <ExerciseCard key={`${e.exerciseId}-${i}`} exercise={e} last={historyOf(others, e.exerciseId)[0]} now={now} onChange={(x) => setExercise(i, x)} onHistory={() => setHistory(e)} />
      ))}

      <button className="soft" onClick={() => setPicking(true)}><Icon name="plus" size={20} /> Übung hinzufügen</button>

      {picking && (
        <ExercisePicker
          onClose={() => setPicking(false)}
          onPick={(x) => { onChange({ ...workout, exercises: [...workout.exercises, addExercise(x, others)] }); setPicking(false) }}
        />
      )}
      {history && <ExerciseHistory exercise={history} now={now} onClose={() => setHistory(null)} />}
    </>
  )
}

function ExerciseCard({ exercise, last, now, onChange, onHistory }: {
  exercise: WorkoutExercise
  last: { date: string; sets: WorkoutSet[] } | undefined
  now: string
  onChange: (e: WorkoutExercise | null) => void
  onHistory: () => void
}) {
  const { kind, sets, name } = exercise
  const setSets = (next: WorkoutSet[]) => onChange({ ...exercise, sets: next })
  return (
    <section className="card exercise" aria-label={name}>
      <header>
        <h2>{name}</h2>
        <button className="icon-btn" aria-label={`${name} entfernen`} onClick={() => {
          if (!sets.some((s) => s.done) || confirm(`${name} mit allen Sätzen entfernen?`)) onChange(null)
        }}><Icon name="close" size={18} /></button>
      </header>
      {last && (
        <button className="last" onClick={onHistory}>
          <span>{formatDay(last.date, now)}: {last.sets.map((s) => describeSet(kind, s)).join(', ')}</span>
          <Icon name="next" size={16} />
        </button>
      )}
      <div className="sets">
        <div className="set head" aria-hidden="true"><span>Satz</span>{FIELDS[kind].map((f) => <span key={f.field}>{f.unit}</span>)}<span /></div>
        {sets.map((s, i) => (
          <SetRow key={i} index={i} kind={kind} set={s} exercise={name} onChange={(x) => setSets(sets.map((o, j) => (j === i ? x : o)))} />
        ))}
      </div>
      <div className="two-btn">
        <button className="ghost" disabled={sets.length <= 1} onClick={() => setSets(sets.slice(0, -1))}>Satz entfernen</button>
        <button className="ghost" onClick={() => setSets([...sets, { ...sets.at(-1), done: false }])}>+ Satz</button>
      </div>
    </section>
  )
}

function SetRow({ index, kind, set, exercise, onChange }: { index: number; kind: Kind; set: WorkoutSet; exercise: string; onChange: (s: WorkoutSet) => void }) {
  const change = (field: SetField, v: number | undefined) => {
    const next = { ...set }
    if (v === undefined) delete next[field]
    else next[field] = v
    if (!isComplete(kind, next)) next.done = false
    onChange(next)
  }
  const label = `${exercise}, Satz ${index + 1}`
  return (
    <div className={`set${set.done ? ' done' : ''}`}>
      <span>{index + 1}</span>
      {FIELDS[kind].map((f) => (
        <Cell key={f.field} label={`${label}, ${f.label}`} value={set[f.field]} max={f.max} onChange={(v) => change(f.field, v)} />
      ))}
      <button className="check" role="checkbox" aria-checked={set.done} aria-label={`${label} geschafft`} disabled={!isComplete(kind, set)} onClick={() => onChange({ ...set, done: !set.done })}>
        <Icon name="check" size={20} />
      </button>
    </div>
  )
}

function Cell({ label, value, max, onChange }: { label: string; value: number | undefined; max: number; onChange: (v: number | undefined) => void }) {
  const show = (v: number | undefined) => (v === undefined ? '' : String(v).replace('.', ','))
  const [text, setText] = useState(() => show(value))
  useEffect(() => {
    if (value !== undefined && value !== parseNumber(text)) setText(show(value))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value])
  const n = parseNumber(text)
  return (
    <input
      inputMode="decimal"
      autoComplete="off"
      aria-label={label}
      aria-invalid={text.trim() !== '' && (n === null || n > max)}
      placeholder="–"
      value={text}
      onFocus={(e) => e.target.select()}
      onChange={(e) => {
        setText(e.target.value)
        const v = parseNumber(e.target.value)
        onChange(v !== null && v <= max ? v : undefined)
      }}
    />
  )
}
