const MAX_SIDE = 1280

/** Verkleinert ein Foto und speichert es neu als JPEG. Dabei fallen auch
 *  Aufnahmeort und Kameradaten weg, die im Original stecken können. */
export async function shrink(file: File): Promise<{ url: string; base64: string }> {
  const source = URL.createObjectURL(file)
  try {
    const img = new Image()
    img.src = source
    await img.decode()
    const scale = Math.min(1, MAX_SIDE / Math.max(img.naturalWidth, img.naturalHeight))
    const canvas = document.createElement('canvas')
    canvas.width = Math.round(img.naturalWidth * scale)
    canvas.height = Math.round(img.naturalHeight * scale)
    canvas.getContext('2d')!.drawImage(img, 0, 0, canvas.width, canvas.height)
    const url = canvas.toDataURL('image/jpeg', 0.85)
    return { url, base64: url.slice(url.indexOf(',') + 1) }
  } catch {
    throw new Error('Dieses Bild lässt sich nicht öffnen. Bitte ein anderes Foto wählen.')
  } finally {
    URL.revokeObjectURL(source)
  }
}
