import { formatDay } from '../core/dates'
import { bestSet, describeSet, historyOf } from '../core/training'
import type { WorkoutExercise } from '../core/types'
import { useAppState } from '../store'
import { Sheet } from './components'

export function ExerciseHistory({ exercise, now, onClose }: { exercise: WorkoutExercise; now: string; onClose: () => void }) {
  const { workouts } = useAppState()
  const list = historyOf(workouts, exercise.exerciseId)
  const best = bestSet(exercise.kind, list.flatMap((h) => h.sets))
  return (
    <Sheet title={exercise.name} onClose={onClose}>
      {best && <section className="card"><span className="muted">Dein bester Satz</span><p className="goal-line"><b>{describeSet(exercise.kind, best)}</b></p></section>}
      <ul className="rows plain card">
        {list.map((h, i) => (
          <li key={i}><span><b>{formatDay(h.date, now)}{h.date.slice(0, 4) !== now.slice(0, 4) && ` ${h.date.slice(0, 4)}`}</b><small>{h.sets.map((s) => describeSet(exercise.kind, s)).join(', ')}</small></span></li>
        ))}
      </ul>
    </Sheet>
  )
}
