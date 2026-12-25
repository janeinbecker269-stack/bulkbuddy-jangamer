// Gemeinsamer Start für die Browser-Tests: liefert die gebaute App aus und öffnet sie im Handyformat.
const { chromium } = require('playwright')
const http = require('http'), fs = require('fs'), path = require('path'), os = require('os')
const DIST = path.join(__dirname, '../../dist')
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm', '.svg': 'image/svg+xml', '.png': 'image/png', '.webmanifest': 'application/manifest+json' }

exports.run = async (scenario) => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'bulkbuddy-'))
  const server = http.createServer((q, r) => {
    let u = q.url.split('?')[0].replace('/bulk/', '/')
    if (u === '/') u = '/index.html'
    const f = path.join(DIST, u)
    if (!fs.existsSync(f)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { 'content-type': TYPES[path.extname(f)] || 'application/octet-stream' })
    r.end(fs.readFileSync(f))
  })
  await new Promise((r) => server.listen(0, r))
  const browser = await chromium.launch({ args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream', `--use-file-for-fake-video-capture=${__dirname}/camera.mjpeg`] })
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, hasTouch: true, isMobile: true, locale: 'de-DE', timezoneId: 'Europe/Berlin', permissions: ['camera', 'clipboard-read', 'clipboard-write'], acceptDownloads: true })
  const page = await context.newPage()
  page.setDefaultTimeout(6000)
  const errors = []
  page.on('pageerror', (e) => errors.push(e.message))
  page.on('console', (m) => m.type() === 'error' && !/ERR_FAILED|ERR_INTERNET|Failed to load/.test(m.text()) && errors.push(m.text()))
  const t = {
    page, context, dir, server,
    url: `http://localhost:${server.address().port}/bulk/`,
    ok: (c, m) => { console.log((c ? 'ok   ' : 'FEHLER ') + m); if (!c) process.exitCode = 1 },
    btn: (name, o = {}) => page.getByRole('button', { name, ...o }),
    box: (name) => page.getByRole('textbox', { name, exact: true }),
    shot: async (n) => { await page.waitForTimeout(350); await page.screenshot({ path: `${dir}/${n}.png` }) },
    onboard: async () => {
      await page.goto(t.url)
      await page.getByLabel('Geburtsjahr').fill('2008')
      await page.getByLabel('Größe').fill('180')
      await page.getByLabel('Gewicht', { exact: true }).fill('70,5')
      await t.btn('Ziel berechnen').click()
      await t.btn('Los geht’s').click()
      await page.getByText('kcal übrig').waitFor()
    },
    /** Nichts darf auf kleinen Handys seitlich herausragen. */
    fits: async (what) => {
      for (const width of [320, 390]) {
        await page.setViewportSize({ width, height: 844 })
        await page.waitForTimeout(150)
        const over = await page.evaluate(() => Math.max(...[document.documentElement, ...document.querySelectorAll('dialog[open]')].map((e) => e.scrollWidth - e.clientWidth)))
        if (over > 0) t.ok(false, `${what} ragt bei ${width}px um ${over}px heraus`)
        if (over > 0) console.log(await page.evaluate(() => [...document.querySelectorAll('main *')].filter((e) => e.getBoundingClientRect().right > innerWidth + 1 || e.scrollWidth > e.clientWidth + 1).slice(0, 6).map((e) => e.tagName + '.' + (e.className.baseVal ?? e.className) + ' ' + Math.round(e.getBoundingClientRect().right))))
      }
    },
  }
  try {
    await scenario(t)
    t.ok(errors.length === 0, 'Keine Fehler in der Konsole ' + errors.slice(0, 3).join(' | '))
  } catch (e) {
    console.log('ABBRUCH', e.message.slice(0, 900), errors.slice(0, 3).join(' | '))
    await page.screenshot({ path: `${dir}/abbruch.png` }).catch(() => {})
    process.exitCode = 1
  }
  await browser.close()
  server.close()
  console.log('Bilder:', dir)
}
