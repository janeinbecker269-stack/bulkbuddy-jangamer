// Foto-Schätzung über beide Wege. Der KI-Dienst ist nachgestellt, es fallen keine Kosten an.
const fs = require('fs'), path = require('path')
const essen = [
  { name: 'Reis, gekocht', gramm: 200, kcal_100g: 130, protein_100g: 2.7, kohlenhydrate_100g: 28, fett_100g: 0.3 },
  { name: 'Hähnchenbrust, gebraten', gramm: 150, kcal_100g: 165, protein_100g: 31, kohlenhydrate_100g: 0, fett_100g: 3.6 },
  { name: 'Öl', gramm: 10, kcal_100g: 884, protein_100g: 0, kohlenhydrate_100g: 0, fett_100g: 100 },
]
const answer = JSON.stringify({ essen, hinweis: 'Die Ölmenge ist unsicher.' })
const photo = path.join(__dirname, '../../public/icon-512.png')
const KEY = 'sk-ant-api03-' + 'x'.repeat(40)

require('./setup.cjs').run(async ({ page: p, context, ok, btn, shot, onboard, fits, dir }) => {
  let mode = 'ok', sent = null
  await context.route('https://api.anthropic.com/**', async (r) => {
    const headers = { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*' }
    if (r.request().method() === 'OPTIONS') return r.fulfill({ status: 200, headers })
    sent = { body: r.request().postDataJSON(), headers: r.request().headers() }
    if (mode === 'key') return r.fulfill({ status: 401, headers, contentType: 'application/json', body: '{"type":"error","error":{"type":"authentication_error","message":"invalid x-api-key"}}' })
    if (mode === 'credit') return r.fulfill({ status: 400, headers, contentType: 'application/json', body: '{"type":"error","error":{"type":"invalid_request_error","message":"Your credit balance is too low"}}' })
    r.fulfill({ status: 200, headers, contentType: 'application/json', body: JSON.stringify({ id: 'msg_1', type: 'message', role: 'assistant', model: 'test', content: [{ type: 'text', text: answer }], stop_reason: 'end_turn', stop_sequence: null, usage: { input_tokens: 1, output_tokens: 1 } }) })
  })
  await onboard()

  // Weg 1: kostenlos über die Claude-App
  await btn('Essen', { exact: true }).click()
  await btn('Foto', { exact: true }).click()
  await p.getByLabel('Was sieht man nicht?').fill('mit Öl gebraten')
  await btn('Auftrag kopieren').click()
  const copied = await p.evaluate(() => navigator.clipboard.readText())
  ok(copied.includes('mit Öl gebraten') && copied.includes('"essen"'), 'Auftrag kopiert, mit Zusatzangabe')
  await shot('f1-app')
  await fits('Foto-Anleitung')
  await p.getByLabel('Antwort von Claude').fill('Das sieht lecker aus {')
  await btn('Schätzung ansehen').click()
  ok(await p.getByText('keine lesbare Schätzung').isVisible(), 'Unlesbare Antwort wird erklärt')
  await p.getByLabel('Antwort von Claude').fill('```json\n' + answer + '\n```')
  await p.getByText('≈ 596 kcal').waitFor()
  ok(true, 'Eingefügte Antwort ergibt 260 + 247,5 + 88,4 = 596 kcal')
  await p.getByLabel('Menge Reis, gekocht').fill('300')
  ok(await p.getByText('≈ 726 kcal').isVisible(), 'Menge ändern rechnet neu')
  await btn('Öl entfernen').click()
  ok(await p.getByText('≈ 638 kcal').isVisible(), 'Bestandteil entfernen rechnet neu')
  await shot('f2-pruefen')
  await fits('Schätzung prüfen')
  await btn('Mittagessen', { exact: true }).click()
  await btn('Eintragen', { exact: true }).click()
  await btn(/^Mittagessen .*kcal/).click()
  ok(await btn(/^Reis, gekocht 300 g.*geschätzt/).isVisible(), 'Eingetragen und als geschätzt markiert')
  await shot('f3-heute')

  // Weg 2: direkt mit eigenem Schlüssel
  await btn('Profil').click()
  await shot('f4-profil')
  await btn(/^Foto-Scanner/).click()
  await p.getByLabel('API-Schlüssel').fill('falsch-geschrieben')
  ok(await btn('Speichern').isDisabled(), 'Unsinniger Schlüssel abgelehnt')
  await shot('f5-einrichten')
  await p.getByLabel('API-Schlüssel').fill(KEY)
  await btn('Speichern').click()
  await p.getByText('Die direkte Auswertung ist an').waitFor()
  await btn('Schließen').click()
  await btn('Essen', { exact: true }).click()
  await btn('Foto', { exact: true }).click()
  await p.getByLabel('Foto aufnehmen').setInputFiles(photo)
  await p.getByText('≈ 596 kcal').waitFor()
  const image = sent.body.messages[0].content[0]
  ok(image.type === 'image' && image.source.media_type === 'image/jpeg' && Buffer.from(image.source.data, 'base64').subarray(0, 2).toString('hex') === 'ffd8', 'Foto als verkleinertes JPEG gesendet')
  ok(sent.headers.authorization === `Bearer ${KEY}`, 'Mit eigenem Schlüssel')
  await btn('Eintragen', { exact: true }).click()
  for (const [m, text] of [['key', 'wird nicht angenommen'], ['credit', 'Guthaben ist aufgebraucht']]) {
    mode = m
    await btn('Essen', { exact: true }).click()
    await btn('Foto', { exact: true }).click()
    await p.getByLabel('Aus Fotos wählen').setInputFiles(photo)
    await p.getByText(text).waitFor()
    ok(true, `Fehler verständlich erklärt: ${text}`)
    await btn('Schließen').click()
  }
  fs.writeFileSync(dir + '/kein-bild.jpg', 'x')
  await btn('Essen', { exact: true }).click()
  await btn('Foto', { exact: true }).click()
  await p.getByLabel('Aus Fotos wählen').setInputFiles(dir + '/kein-bild.jpg')
  ok(await p.getByText('lässt sich nicht öffnen').waitFor().then(() => true), 'Kaputtes Bild erklärt')
  await btn('Schließen').click()

  // Der Schlüssel darf nie im Backup landen und muss beim Löschen verschwinden.
  await btn('Profil').click()
  await btn(/^Backup/).click()
  const [dl] = await Promise.all([p.waitForEvent('download'), btn('Backup sichern').click()])
  await dl.saveAs(dir + '/backup.json')
  ok(!fs.readFileSync(dir + '/backup.json', 'utf8').includes('sk-ant'), 'Schlüssel ist nicht im Backup')
  await btn('Schließen').click()
  p.once('dialog', (d) => d.accept())
  await btn('Alle Daten löschen').click()
  await p.getByText('Wie viel musst du essen?').waitFor()
  ok(await p.evaluate(() => localStorage.length) === 0, 'Alles löschen entfernt auch den Schlüssel')
})
