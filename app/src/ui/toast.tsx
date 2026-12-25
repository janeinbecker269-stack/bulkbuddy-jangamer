import { createContext, useCallback, useContext, useRef, useState, type ReactNode } from 'react'

interface Toast { text: string; undo?: () => void }
const Ctx = createContext<(t: Toast) => void>(() => {})
export const useToast = () => useContext(Ctx)

export function ToastHost({ children }: { children: ReactNode }) {
  const [toast, setToast] = useState<Toast | null>(null)
  const timer = useRef(0)
  const show = useCallback((t: Toast) => {
    clearTimeout(timer.current)
    setToast(t)
    timer.current = window.setTimeout(() => setToast(null), t.undo ? 6000 : 3000)
  }, [])
  return (
    <Ctx.Provider value={show}>
      {children}
      <div className="toast-area" role="status">
        {toast && (
          <div className="toast">
            <span>{toast.text}</span>
            {toast.undo && <button onClick={() => { toast.undo!(); setToast(null) }}>Rückgängig</button>}
          </div>
        )}
      </div>
    </Ctx.Provider>
  )
}
