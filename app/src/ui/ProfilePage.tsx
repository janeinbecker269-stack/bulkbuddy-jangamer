import { useRef, useState } from 'react'
import { parseBackup } from '../core/backup'
import { dayNumber, formatDay } from '../core/dates'
import { calculateTargets, goalFor, withGoal } from '../core/nutrition'
import { emptyState, type OwnFood, type State } from '../core/types'
import { replaceAll, update, useAppState } from '../store'
import { BodyForm } from './BodyForm'
import { Sheet } from './components'
import { download } from './file'
import { int, summary } from './format'
import { GoalForm } from './GoalForm'
import { OwnFoodForm } from './OwnFoodForm'
import { useToast } from './toast'

type Open = null | 'goal' | 'body' | 'sources' | { food: OwnFood } | { restore: State }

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

  return (
    <>
      <h1>Profil</h1>
      <section className="card">
        <h2>Tagesziel</h2>
        <p className="goal-line"><b>{int(goal.kcal)} kcal</b></p>
        <p className="muted">{int(goal.p)} g Protein · {int(goal.c)} g Kohlenhydrate · {int(goal.f)} g Fett</p>
        <div className="two-btn">
          <button className="soft" onClick={() => setOpen('body')}>Neu berechnen</button>
          <button className="soft" onClick={() => setOpen('goal')}>Selbst festlegen</button>
        </div>
      </section>

      <section className="card">
        <h2>Backup</h2>
        <p>Deine Daten liegen nur auf diesem Gerät. Sichere sie ab und zu als Datei, zum Beispiel in „Dateien“ oder per Mail an dich selbst.</p>
        <p className={backupAge === null || backupAge > 14 ? 'note' : 'muted'}>
          {state.lastBackup === null ? 'Noch kein Backup erstellt.' : `Letztes Backup: ${formatDay(state.lastBackup, now)}`}
        </p>
        <div className="two-btn">
          <button className="soft" onClick={() => void backup()}>Backup sichern</button>
          <button className="soft" onClick={() => file.current?.click()}>Backup einspielen</button>
        </div>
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
      </section>

      {state.ownFoods.length > 0 && (
        <section className="card">
          <h2>Eigene Lebensmittel</h2>
          <ul className="rows">
            {state.ownFoods.map((o) => (
              <li key={o.id}><button onClick={() => setOpen({ food: o })}><span><b>{o.name}</b><small>{summary(o.per100)} pro 100 g</small></span></button></li>
            ))}
          </ul>
        </section>
      )}

      <section className="card stack">
        <button className="ghost" onClick={() => setOpen('sources')}>Quellen und Datenschutz</button>
        <button className="danger" onClick={() => {
          if (confirm('Wirklich alle Daten auf diesem Gerät löschen? Das lässt sich ohne Backup nicht rückgängig machen.')) replaceAll(emptyState())
        }}>Alle Daten löschen</button>
      </section>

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
          <p>Das Backup enthält {int(open.restore.entries.length)} Tagebucheinträge und {int(open.restore.weights.length)} Gewichtsmessungen.</p>
          <p className="note">Es ersetzt alles, was gerade auf diesem Gerät ist: {int(state.entries.length)} Einträge und {int(state.weights.length)} Messungen.</p>
          <button className="primary" onClick={() => { replaceAll(open.restore); toast({ text: 'Backup eingespielt' }); close() }}>Ersetzen</button>
          <button className="ghost" onClick={close}>Abbrechen</button>
        </Sheet>
      )}
    </>
  )
}

function Sources({ onClose }: { onClose: () => void }) {
  return (
    <Sheet title="Quellen und Datenschutz" onClose={onClose}>
      <div className="prose">
        <h3>Datenschutz</h3>
        <p>Alles, was du einträgst, bleibt auf diesem Gerät. Es gibt kein Konto, keine Werbung und keine Auswertung. Nur beim Barcode-Nachschlagen wird die Barcode-Nummer an Open Food Facts gesendet, das dabei wie jede Webseite auch deine IP-Adresse sieht.</p>
        <h3>Nährwerte</h3>
        <p>Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS), Version 4.0. Karlsruhe. <a href="https://doi.org/10.25826/Data20251217-134202-0" target="_blank" rel="noreferrer">DOI 10.25826/Data20251217-134202-0</a>, Lizenz <a href="https://creativecommons.org/licenses/by/4.0/deed.de" target="_blank" rel="noreferrer">CC BY 4.0</a>. Änderungen: auf vier Nährwerte gekürzt, gerundet, Spuren als 0 gewertet, häufige Lebensmittel umbenannt.</p>
        <p>Produkte per Barcode: <a href="https://world.openfoodfacts.org" target="_blank" rel="noreferrer">Open Food Facts</a>, Lizenz <a href="https://opendatacommons.org/licenses/odbl/1-0/" target="_blank" rel="noreferrer">ODbL</a>.</p>
        <p>Portionsgewichte wie „1 Scheibe“ sind eigene, gerundete Richtwerte. Wiegen ist genauer.</p>
        <h3>Kalorienziel</h3>
        <p>Grundumsatz nach Mifflin-St Jeor mal Aktivitätsfaktor, plus 10 oder 15 % zum Zunehmen. Protein: 1,8 g pro kg Körpergewicht, Fett: 0,9 g pro kg, der Rest sind Kohlenhydrate. Das sind Schätzwerte für gesunde Erwachsene und kein ärztlicher Rat.</p>
      </div>
    </Sheet>
  )
}
