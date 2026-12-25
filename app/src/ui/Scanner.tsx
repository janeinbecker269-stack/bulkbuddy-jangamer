import { useEffect, useRef, useState } from 'react'
import { prepareZXingModule, readBarcodes } from 'zxing-wasm/reader'
import wasmUrl from 'zxing-wasm/reader/zxing_reader.wasm?url'
import { isValidBarcode, parseProduct, type Product } from '../core/product'
import type { OwnFood } from '../core/types'

// Die Leseerkennung läuft komplett auf dem Gerät. Das Kamerabild wird nirgendwohin gesendet.
prepareZXingModule({ overrides: { locateFile: (path: string, prefix: string) => (path.endsWith('.wasm') ? wasmUrl : prefix + path) } })

async function lookUp(code: string): Promise<Product | null> {
  const url = `https://world.openfoodfacts.org/api/v3/product/${code}.json?fields=product_name,product_name_de,brands,nutriments`
  const res = await fetch(url, { signal: AbortSignal.timeout(12_000), referrerPolicy: 'no-referrer', credentials: 'omit' })
  if (res.status === 404) return null
  if (!res.ok) throw new Error(String(res.status))
  return parseProduct(await res.json())
}

export default function Scanner({ knownFood, onKnown, onProduct }: {
  knownFood: (code: string) => OwnFood | undefined
  onKnown: (o: OwnFood) => void
  onProduct: (code: string, p: Product | null) => void
}) {
  const video = useRef<HTMLVideoElement>(null)
  const [camera, setCamera] = useState<'starting' | 'on' | 'denied' | 'none'>('starting')
  const [code, setCode] = useState<string | null>(null)
  const [failed, setFailed] = useState(false)
  const [typed, setTyped] = useState('')
  const [attempt, setAttempt] = useState(0)

  // Kamera an und etwa fünfmal pro Sekunde nach einem Barcode suchen
  useEffect(() => {
    if (code) return
    let stopped = false
    let stream: MediaStream | null = null
    let timer = 0
    const canvas = document.createElement('canvas')
    const ctx = canvas.getContext('2d', { willReadFrequently: true })!

    const scan = async () => {
      const v = video.current
      if (stopped) return
      if (v && v.videoWidth > 0) {
        const scale = Math.min(1, 1280 / v.videoWidth)
        canvas.width = v.videoWidth * scale
        canvas.height = v.videoHeight * scale
        ctx.drawImage(v, 0, 0, canvas.width, canvas.height)
        try {
          const hits = await readBarcodes(ctx.getImageData(0, 0, canvas.width, canvas.height), { formats: ['EAN-13', 'EAN-8', 'UPC-A'], maxNumberOfSymbols: 1 })
          const text = hits[0]?.text
          if (!stopped && text && isValidBarcode(text)) return setCode(text)
        } catch {
          if (!stopped) setCamera('none')
          return
        }
      }
      if (!stopped) timer = window.setTimeout(scan, 200)
    }

    const start = async () => {
      if (!navigator.mediaDevices?.getUserMedia) return setCamera('none')
      try {
        stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment', width: { ideal: 1280 } }, audio: false })
      } catch (e) {
        if (!stopped) setCamera((e as Error).name === 'NotAllowedError' ? 'denied' : 'none')
        return
      }
      if (stopped) return stream.getTracks().forEach((t) => t.stop())
      video.current!.srcObject = stream
      await video.current!.play().catch(() => {})
      setCamera('on')
      void scan()
    }
    void start()
    return () => {
      stopped = true
      clearTimeout(timer)
      stream?.getTracks().forEach((t) => t.stop())
    }
  }, [code])

  // Produkt nachschlagen: erst eigene Liste, dann Open Food Facts
  useEffect(() => {
    if (!code) return
    const known = knownFood(code)
    if (known) return onKnown(known)
    let stopped = false
    lookUp(code).then(
      (p) => !stopped && onProduct(code, p),
      () => !stopped && setFailed(true),
    )
    return () => void (stopped = true)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [code, attempt])

  if (code) {
    return failed ? (
      <div className="stack">
        <p className="note" role="alert">Der Code {code} wurde erkannt, aber Open Food Facts ist gerade nicht erreichbar. Bist du offline?</p>
        <button className="primary" onClick={() => { setFailed(false); setAttempt((n) => n + 1) }}>Noch mal versuchen</button>
        <button className="soft" onClick={() => onProduct(code, null)}>Werte selbst eintippen</button>
      </div>
    ) : (
      <p className="muted center" role="status">Code {code} erkannt. Produkt wird gesucht …</p>
    )
  }

  const clean = typed.replace(/\s/g, '')
  return (
    <div className="stack">
      {(camera === 'starting' || camera === 'on') && (
        <div className="camera">
          <video ref={video} muted playsInline aria-label="Kamerabild" />
          <span className="aim" />
        </div>
      )}
      {camera === 'on' && <p className="muted center">Halte den Barcode waagerecht in den Rahmen.</p>}
      {camera === 'denied' && <p className="note">Die Kamera ist nicht erlaubt. Du kannst sie in den Browser-Einstellungen freigeben oder die Nummer unter dem Barcode eintippen.</p>}
      {camera === 'none' && <p className="note">Hier ist keine Kamera verfügbar. Tippe die Nummer unter dem Barcode ein.</p>}
      <form className="stack" onSubmit={(e) => { e.preventDefault(); if (isValidBarcode(clean)) setCode(clean) }}>
        <div className="field">
          <label htmlFor="barcode">Nummer unter dem Barcode</label>
          <input id="barcode" inputMode="numeric" autoComplete="off" value={typed} onChange={(e) => setTyped(e.target.value)} />
          {clean.length >= 13 && !isValidBarcode(clean) && <p className="error">Diese Nummer stimmt nicht. Bitte noch mal vergleichen.</p>}
        </div>
        <button className="soft" disabled={!isValidBarcode(clean)}>Suchen</button>
      </form>
      <p className="muted">Zum Nachschlagen wird nur die Barcode-Nummer an Open Food Facts gesendet. Das Kamerabild bleibt auf dem Gerät.</p>
    </div>
  )
}
