import { useRef, useState } from 'react'
import { parseBackup } from '../core/backup'
import { dayNumber, formatDay } from '../core/dates'
import { calculateTargets, goalFor, withGoal } from '../core/nutrition'
import { emptyState, type OwnFood, type State } from '../core/types'
import { replaceAll, update, useAppState } from '../store'
import { BodyForm } from './BodyForm'
import { Icon, Sheet } from './components'
import { download } from './file'
import { int, summary } from './format'
import { GoalForm } from './GoalForm'
import { OwnFoodForm } from './OwnFoodForm'
import { PhotoSetup } from './PhotoSetup'
import { Sources } from './Sources'
import { useToast } from './toast'
import { readKey, writeKey } from '../photo/key'

type Open = null | 'goal' | 'body' | 'sources' | 'photo' | 'backup' | 'foods' | { food: OwnFood } | { restore: State }

export function ProfilePage({ now }: { now: string }) {
  const state = useAppState()
  const toast = useToast()
  const [open, setOpen] = useState<Open>(null)
  const [error, setError] = useState('')
  const file = useRef<HTMLInputElement>(null)
  const goal = goalFor(state.goals, now)!
  const year = Number(now.slice(0, 4))
  const close = () => setOpen(null)
  const backupAge = state.lastBackup ? dayNumber(now) - dayNumber(state.lastBackup) : null

  const backup = async () => {
    const next = { ...state, lastBackup: now }
    if (await download(`bulkbuddy-backup-${now}.json`, JSON.stringify(next, null, 1))) {
      update((s) => ({ ...s, lastBackup: now }))
      toast({ text: 'Backup erstellt' })
    }
  }

  const oldBackup = backupAge === null || backupAge > 14
  const row = (title: string, text: string, target: Open, warn = false) => (
    <li>
      <button onClick={() => { setError(''); setOpen(target) }}>
        <span><b>{title}</b><small className={warn ? 'warn' : undefined}>{text}</small></span>
        <Icon name="next" size={18} />
      </button>
    </li>
  )

  return (
    <>
      <h1>Profil</h1>
      <section className="card">
        <span className="muted">Dein Tagesziel</span>
        <p className="goal-line"><b>{int(goal.kcal)} kcal</b></p>
        <p className="muted">{int(goal.p)} g Protein · {int(goal.c)} g Kohlenhydrate · {int(goal.f)} g Fett</p>
      </section>
      <ul className="rows card">
        {row('Ziel neu berechnen', 'Körper, Aktivität, Tempo', 'body')}
        {row('Ziel selbst festlegen', 'Kalorien und Makros eintippen', 'goal')}
      </ul>
      <ul className="rows card">
        {row('Foto-Scanner', readKey() ? 'Direkte Auswertung ist an' : 'Läuft über die Claude-App', 'photo')}
        {row('Eigene Lebensmittel', state.ownFoods.length === 0 ? 'Noch keine' : `${state.ownFoods.length} gespeichert`, 'foods')}
      </ul>
      <ul className="rows card">
        {row('Backup', state.lastBackup === null ? 'Noch keins erstellt' : `Zuletzt: ${formatDay(state.lastBackup, now)}`, 'backup', oldBackup)}
        {row('Quellen und Datenschutz', 'Woher die Werte kommen', 'sources')}
      </ul>
      <button className="danger" onClick={() => {
        if (!confirm('Wirklich alle Daten auf diesem Gerät löschen? Das lässt sich ohne Backup nicht rückgängig machen.')) return
        writeKey(null)
        replaceAll(emptyState())
      }}>Alle Daten löschen</button>

      {open === 'photo' && <PhotoSetup onClose={close} />}
      {open === 'foods' && (
        <Sheet title="Eigene Lebensmittel" onClose={close}>
          {state.ownFoods.length === 0 ? (
            <p className="empty">Hier erscheinen Lebensmittel, die du selbst anlegst oder per Barcode scannst.</p>
          ) : (
            <ul className="rows card">
              {state.ownFoods.map((o) => (
                <li key={o.id}><button onClick={() => setOpen({ food: o })}><span><b>{o.name}</b><small>{summary(o.per100)} pro 100 g</small></span><Icon name="next" size={18} /></button></li>
              ))}
            </ul>
          )}
        </Sheet>
      )}
      {open === 'backup' && (
        <Sheet title="Backup" onClose={close}>
          <p>Deine Daten liegen nur auf diesem Gerät. Sichere sie ab und zu als Datei, zum Beispiel in „Dateien“ oder per Mail an dich selbst.</p>
          <p className={oldBackup ? 'note' : 'muted'}>{state.lastBackup === null ? 'Noch kein Backup erstellt.' : `Letztes Backup: ${formatDay(state.lastBackup, now)}`}</p>
          <button className="primary" onClick={() => void backup()}>Backup sichern</button>
          <button className="soft" onClick={() => file.current?.click()}>Backup einspielen</button>
          {error && <p className="error" role="alert">{error}</p>}
          <input ref={file} type="file" accept=".json,application/json" hidden aria-label="Backup-Datei" onChange={async (e) => {
            const f = e.target.files?.[0]
            e.target.value = ''
            setError('')
            if (!f) return
            try {
              const s = parseBackup(await f.text())
              if (s.goals.length === 0) throw new Error('In dieser Datei ist noch kein Tagesziel gespeichert.')
              setOpen({ restore: s })
            } catch (err) {
              setError((err as Error).message)
            }
          }} />
        </Sheet>
      )}
      {open === 'body' && (
        <Sheet title="Ziel neu berechnen" onClose={close}>
          <BodyForm initial={state.profile} weight={state.weights.at(-1)?.kg ?? null} year={year} submit="Berechnen und übernehmen" onSubmit={(profile, kg) => {
            const targets = calculateTargets(profile, kg, year)
            const changed = state.weights.at(-1)?.kg !== kg
            update((s) => ({
              ...s, profile, goals: withGoal(s.goals, targets, now),
              weights: changed ? [...s.weights.filter((w) => w.date !== now), { date: now, kg }].sort((a, b) => a.date.localeCompare(b.date)) : s.weights,
            }))
            toast({ text: `Neues Ziel: ${int(targets.kcal)} kcal` })
            close()
          }} />
        </Sheet>
      )}
      {open === 'goal' && (
        <Sheet title="Ziel festlegen" onClose={close}>
          <p className="muted">Gilt ab heute. Vergangene Tage behalten ihr altes Ziel.</p>
          <GoalForm initial={goal} submit="Speichern" onSubmit={(t) => {
            update((s) => ({ ...s, goals: withGoal(s.goals, t, now) }))
            toast({ text: 'Ziel gespeichert' })
            close()
          }} />
        </Sheet>
      )}
      {open === 'sources' && <Sources onClose={close} />}
      {open && typeof open === 'object' && 'food' in open && (
        <Sheet title="Lebensmittel ändern" onClose={close}>
          <OwnFoodForm initial={{ name: open.food.name, ...open.food.per100 }} submit="Speichern" onSubmit={(name, per100) => {
            update((s) => ({ ...s, ownFoods: s.ownFoods.map((o) => (o.id === open.food.id ? { ...o, name, per100 } : o)) }))
            close()
          }} />
          <p className="muted">Bisherige Einträge im Tagebuch bleiben unverändert.</p>
          <button className="danger" onClick={() => {
            const { food } = open
            update((s) => ({ ...s, ownFoods: s.ownFoods.filter((o) => o.id !== food.id) }))
            toast({ text: `${food.name} gelöscht`, undo: () => update((s) => ({ ...s, ownFoods: [...s.ownFoods, food] })) })
            close()
          }}>Lebensmittel löschen</button>
        </Sheet>
      )}
      {open && typeof open === 'object' && 'restore' in open && (
        <Sheet title="Backup einspielen" onClose={close}>
          <p>Das Backup enthält {int(open.restore.entries.length)} Tagebucheinträge, {int(open.restore.workouts.length)} Trainings und {int(open.restore.weights.length)} Gewichtsmessungen.</p>
          <p className="note">Es ersetzt alles, was gerade auf diesem Gerät ist: {int(state.entries.length)} Einträge, {int(state.workouts.length)} Trainings und {int(state.weights.length)} Messungen.</p>
          <button className="primary" onClick={() => { replaceAll(open.restore); toast({ text: 'Backup eingespielt' }); close() }}>Ersetzen</button>
          <button className="ghost" onClick={close}>Abbrechen</button>
        </Sheet>
      )}
    </>
  )
}
