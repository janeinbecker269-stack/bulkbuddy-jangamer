import { useRef, useState } from 'react'
import { parseBackup } from '../core/backup'
import { today } from '../core/dates'
import { calculateTargets, maintenance, withGoal } from '../core/nutrition'
import type { Profile } from '../core/types'
import { replaceAll, update } from '../store'
import { BodyForm } from './BodyForm'
import { int } from './format'
import { GoalForm } from './GoalForm'

export function Onboarding() {
  const [body, setBody] = useState<{ profile: Profile; kg: number } | null>(null)
  const [step, setStep] = useState<'body' | 'goal'>('body')
  const [error, setError] = useState('')
  const file = useRef<HTMLInputElement>(null)
  const year = new Date().getFullYear()

  if (step === 'goal' && body) {
    const { profile, kg } = body
    return (
      <main className="intro">
        <h1>Dein Tagesziel</h1>
        <p>Du verbrauchst geschätzt etwa <b>{int(maintenance(profile, kg, year))} kcal</b> am Tag. Daraus ergibt sich dieses Ziel. Du kannst es anpassen.</p>
        <section className="card">
          <GoalForm
            initial={calculateTargets(profile, kg, year)}
            submit="Los geht’s"
            onSubmit={(targets) => {
              const day = today()
              update((s) => ({ ...s, profile, goals: withGoal(s.goals, targets, day), weights: [...s.weights.filter((w) => w.date !== day), { date: day, kg }] }))
              scrollTo(0, 0)
            }}
          />
        </section>
        <p className="muted">Das ist ein Schätzwert (Formel: Mifflin-St Jeor) und kein ärztlicher Rat. Ob er stimmt, zeigt dir nach zwei bis drei Wochen die Waage.</p>
        <button className="ghost" onClick={() => setStep('body')}>Zurück</button>
      </main>
    )
  }

  return (
    <main className="intro">
      <h1>Wie viel musst du essen?</h1>
      <p>Ein paar Angaben, dann rechnet BulkBuddy dein Tagesziel aus. Alles bleibt auf diesem Gerät.</p>
      <BodyForm
        initial={body?.profile ?? null}
        weight={body?.kg ?? null}
        year={year}
        submit="Ziel berechnen"
        onSubmit={(profile, kg) => { setBody({ profile, kg }); setStep('goal'); scrollTo(0, 0) }}
      />
      <button className="ghost" onClick={() => file.current?.click()}>Ich habe schon ein Backup</button>
      {error && <p className="error center" role="alert">{error}</p>}
      <input
        ref={file}
        type="file"
        accept=".json,application/json"
        hidden
        onChange={async (e) => {
          const f = e.target.files?.[0]
          e.target.value = ''
          if (!f) return
          try {
            const s = parseBackup(await f.text())
            if (s.goals.length === 0) throw new Error('In dieser Datei ist noch kein Tagesziel gespeichert.')
            replaceAll(s)
          } catch (err) {
            setError((err as Error).message)
          }
        }}
      />
    </main>
  )
}
