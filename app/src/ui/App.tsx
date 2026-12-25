import { useEffect, useLayoutEffect, useState } from 'react'
import { today } from '../core/dates'
import { emptyState, type Meal } from '../core/types'
import { replaceAll, useAppState, useStatus } from '../store'
import { AddFood } from './AddFood'
import { Icon } from './components'
import { download } from './file'
import { mealForNow } from './format'
import { Onboarding } from './Onboarding'
import { ProfilePage } from './ProfilePage'
import { ToastHost } from './toast'
import { TodayPage } from './TodayPage'
import { TrainingPage } from './TrainingPage'
import { WeightPage } from './WeightPage'

const TABS = [
  ['today', 'Heute'],
  ['training', 'Training'],
  ['weight', 'Gewicht'],
  ['profile', 'Profil'],
] as const
type Tab = (typeof TABS)[number][0]

/** Aktueller Kalendertag. Springt weiter, wenn die App über Mitternacht offen bleibt. */
function useToday() {
  const [day, setDay] = useState(today)
  useEffect(() => {
    const check = () => setDay(today())
    const timer = setInterval(check, 30_000)
    document.addEventListener('visibilitychange', check)
    return () => {
      clearInterval(timer)
      document.removeEventListener('visibilitychange', check)
    }
  }, [])
  return day
}

export function App() {
  const status = useStatus()
  const state = useAppState()
  const now = useToday()
  const [tab, setTab] = useState<Tab>('today')
  /** null = immer der heutige Tag */
  const [picked, setPicked] = useState<string | null>(null)
  const [adding, setAdding] = useState<Meal | null>(null)

  // Geschweifte Klammern nötig: scrollTo() liefert in neuen Browsern ein Promise, React erwartet hier nichts.
  useLayoutEffect(() => {
    scrollTo(0, 0)
  }, [tab])

  if (status.kind === 'loading') return null
  if (status.kind === 'corrupt') return <Corrupt raw={status.raw} />
  if (state.goals.length === 0) return <Onboarding />

  const tabButton = ([id, name]: (typeof TABS)[number]) => (
    <button key={id} aria-current={tab === id ? 'page' : undefined} onClick={() => setTab(id)}>
      <Icon name={id} />
      {name}
    </button>
  )
  // Der grüne Knopf trägt für den angezeigten Tag ein, auf anderen Seiten immer für heute.
  const day = tab === 'today' ? (picked ?? now) : now

  return (
    <ToastHost>
      {status.kind === 'memory' && (
        <p className="banner" role="alert">Dieser Browser speichert gerade nichts. Beim Schließen gehen deine Einträge verloren. Öffne die App außerhalb des privaten Modus.</p>
      )}
      {status.kind === 'saveFailed' && (
        <p className="banner" role="alert">Die letzte Änderung konnte nicht gespeichert werden. Prüfe den freien Speicherplatz und sichere deine Daten im Profil.</p>
      )}
      <main key={tab}>
        {tab === 'today' && <TodayPage now={now} day={day} onDay={(d) => setPicked(d === now ? null : d)} onAdd={setAdding} onTraining={() => setTab('training')} />}
        {tab === 'training' && <TrainingPage now={now} />}
        {tab === 'weight' && <WeightPage now={now} />}
        {tab === 'profile' && <ProfilePage now={now} />}
      </main>
      <nav className="tabs" aria-label="Bereiche">
        {TABS.slice(0, 2).map(tabButton)}
        <button className="add" onClick={() => setAdding(mealForNow())}>
          <span><Icon name="plus" size={26} /></span>
          Essen
        </button>
        {TABS.slice(2).map(tabButton)}
      </nav>
      {adding && <AddFood day={day} meal={adding} onClose={() => setAdding(null)} />}
    </ToastHost>
  )
}

function Corrupt({ raw }: { raw: string }) {
  return (
    <main className="intro">
      <h1>Deine Daten sind nicht lesbar</h1>
      <p>Es wurde nichts gelöscht. Sichere zuerst die Rohdaten, damit wir sie reparieren können. Danach kannst du neu starten und ein Backup einspielen.</p>
      <button className="primary" onClick={() => void download('bulkbuddy-rohdaten.json', raw)}>Rohdaten sichern</button>
      <button className="danger" onClick={() => confirm('Wirklich neu starten? Die nicht lesbaren Daten werden überschrieben.') && replaceAll(emptyState())}>Neu starten</button>
    </main>
  )
}
