/** Datei sichern: auf dem Handy über das Teilen-Menü, sonst als Download.
 *  Liefert false, wenn der Nutzer abgebrochen hat. */
export async function download(name: string, content: string): Promise<boolean> {
  const file = new File([content], name, { type: 'application/json' })
  const touch = matchMedia('(pointer: coarse)').matches
  if (touch && navigator.canShare?.({ files: [file] })) {
    try {
      await navigator.share({ files: [file] })
      return true
    } catch (e) {
      if ((e as Error).name === 'AbortError') return false
      // Teilen nicht erlaubt: normaler Download
    }
  }
  const url = URL.createObjectURL(file)
  const a = document.createElement('a')
  a.href = url
  a.download = name
  a.click()
  setTimeout(() => URL.revokeObjectURL(url), 10_000)
  return true
}
