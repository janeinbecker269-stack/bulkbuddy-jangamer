// Überträgt Lebensmittel, Alltagsnamen, Mahlzeitideen und Übungen aus der Web-App in das iOS-Paket
// und erzeugt Referenzwerte, mit denen die Swift-Tests prüfen, dass beide Apps gleich rechnen.
// Aufruf im Ordner app: node tools/export-ios.mjs
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs'
import { createServer } from 'vite'

const core = '../ios/BulkBuddyCore'
const res = `${core}/Sources/BulkBuddyCore/Resources`
const vite = await createServer({ server: { middlewareMode: true }, logLevel: 'silent' })
const load = (p) => vite.ssrLoadModule(p)
const { everyday } = await load('/src/data/everyday.ts')
const { ideas } = await load('/src/data/ideas.ts')
const { exercises } = await load('/src/data/exercises.ts')
const { foods, foodById } = await load('/src/data/foods.ts')
const { buildIndex, normalize, search } = await load('/src/core/search.ts')
const { suggest, planRest } = await load('/src/core/suggest.ts')
const { calculateTargets } = await load('/src/core/nutrition.ts')
const { weeklyRate, withAverage } = await load('/src/core/weight.ts')

copyFileSync('src/data/catalog.json', `${res}/catalog.json`)
const lines = (list) => `[\n${list.map((x) => JSON.stringify(x)).join(',\n')}\n]\n`
writeFileSync(`${res}/everyday.json`, lines(everyday))
writeFileSync(`${res}/ideas.json`, lines(ideas))

// Übungen: Name und Art aus der Web-App, dazu feinere Muskelgruppen, Beschreibung und Alternative.
const rows = (file) => readFileSync(`../ios/tools/${file}`, 'utf8').split('\n').filter((l) => l && !l.startsWith('#'))
const webToFine = { Po: 'Gesäß' }
const details = new Map(rows('exercise-details.txt').map((l) => {
  const [id, muscle, secondary, alternative, info] = l.split('|')
  return [id, { muscle, secondary: secondary ? secondary.split(',') : [], alternative, info }]
}))
const ids = new Set(exercises.map((e) => e.id))
const known = ['Brust', 'Rücken', 'Schultern', 'Bizeps', 'Trizeps', 'Unterarme', 'Quadrizeps', 'Beinbeuger', 'Gesäß', 'Waden', 'Bauch', 'Ganzkörper', 'Cardio']
const full = exercises.map((e) => {
  const d = details.get(e.id)
  if (!d?.info) throw new Error(`Beschreibung fehlt: ${e.id}`)
  if (!ids.has(d.alternative) || d.alternative === e.id) throw new Error(`Alternative unbekannt: ${e.id} → ${d.alternative}`)
  const muscle = d.muscle || webToFine[e.muscle] || e.muscle
  for (const m of [muscle, ...d.secondary]) if (!known.includes(m)) throw new Error(`Muskelgruppe unbekannt: ${e.id} → ${m}`)
  return { ...e, muscle, secondary: d.secondary.filter((m) => m !== muscle), alternative: d.alternative, info: d.info }
})
for (const id of details.keys()) if (!ids.has(id)) throw new Error(`Übung unbekannt: ${id}`)
writeFileSync(`${res}/exercises.json`, lines(full))

const plans = []
for (const l of rows('plans.txt')) {
  if (l.includes('|')) {
    const [name, hint] = l.split('|').map((s) => s.trim())
    plans.push({ id: `vorlage-${plans.length + 1}`, name, hint, exercises: [] })
  } else {
    const [, id, sets, low, high] = l.match(/^(\S+) (\d+) (\d+)-(\d+)$/)
    const e = full.find((x) => x.id === id)
    if (!e) throw new Error(`Übung im Plan unbekannt: ${id}`)
    plans.at(-1).exercises.push({ exerciseId: id, name: e.name, kind: e.kind, sets: +sets, repsLow: +low, repsHigh: +high })
  }
}
writeFileSync(`${res}/plans.json`, lines(plans))

const index = buildIndex(foods)
const queries = ['haferflocken', 'hafe', 'banane', 'milch', 'magerquark', 'broccoli', 'skyr', 'nutella', 'hüttenkäse', 'Haehnchenbrust', 'käse gouda', 'reis gekocht', 'ei', 'lachs', 'Crème', 'pizza', '!!!', 'xyzxyz', 'vollkorn brot', 'öl']
const targets = [[850, 40], [300, 12], [1000, 45], [180, 30], [600, 10]]
const profiles = ['m', 'f'].flatMap((sex) => ['low', 'medium', 'high', 'veryHigh'].flatMap((activity) => ['hold', 'calm', 'fast'].map((pace) => ({ sex, birthYear: 2008, heightCm: 180.5, activity, pace }))))
const weights = Array.from({ length: 24 }, (_, i) => ({ date: `2026-${i < 12 ? '10' : '11'}-${String((i % 12) * 2 + 1).padStart(2, '0')}`, kg: 70 + i * 0.15 + (i % 3) * 0.2 }))
writeFileSync(`${core}/Tests/BulkBuddyCoreTests/Resources/golden.json`, JSON.stringify({
  normalize: ['Hähnchen', 'Haehnchen', 'Müsli', 'Weißbrot', 'Crème brûlée', ' A-B  c ', 'Bauernbrot', 'Sauerkraut', 'Quelle'].map((q) => [q, normalize(q)]),
  search: queries.map((q) => ({ q, ids: search(index, q, 10).map((f) => f.id) })),
  targets: profiles.map((profile) => ({ profile, kg: 70.5, year: 2026, result: calculateTargets(profile, 70.5, 2026) })),
  plans: [[0, 0], [2150, 90], [2990, 128], [3000, 100], [3500, 150]].map(([kcal, p]) => ({ kcal, p, result: planRest({ kcal: 3000, p: 130, f: 65, c: 470 }, { kcal, p, f: 0, c: 0 }) })),
  suggest: targets.flatMap(([kcal, p]) => [null, 'shake', 'vegan'].map((tag) => ({ kcal, p, tag, result: suggest(ideas, foodById, { kcal, p }, tag).map((s) => ({ id: s.idea.id, grams: s.items.map((x) => x.grams), kcal: s.total.kcal })) }))),
  weights: { input: weights, averages: withAverage(weights).map((w) => w.avg), rate: weeklyRate(weights) },
}, null, 1))
await vite.close()
