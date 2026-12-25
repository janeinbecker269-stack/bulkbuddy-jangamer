import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { init } from './store'
import { App } from './ui/App'
import './ui/style.css'

declare const __SINGLE_FILE__: boolean

void init()
createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)

if (import.meta.env.PROD && !__SINGLE_FILE__ && 'serviceWorker' in navigator) {
  navigator.serviceWorker.register('sw.js').catch(() => {})
  // Nach einem Update neu laden, sobald die App im Hintergrund ist und kein Fenster offen steht.
  const updating = navigator.serviceWorker.controller !== null
  let stale = false
  navigator.serviceWorker.addEventListener('controllerchange', () => (stale = updating))
  document.addEventListener('visibilitychange', () => {
    if (stale && document.hidden && !document.querySelector('dialog[open]')) location.reload()
  })
}
