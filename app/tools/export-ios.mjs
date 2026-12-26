// Überträgt Lebensmittel, Alltagsnamen, Mahlzeitideen und Übungen aus der Web-App in das iOS-Paket
// und erzeugt Referenzwerte, mit denen die Swift-Tests prüfen, dass beide Apps gleich rechnen.
// Aufruf im Ordner app: node tools/export-ios.mjs
import { copyFileSync, writeFileSync } from 'node:fs'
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
writeFileSync(`${res}/exercises.json`, lines(exercises))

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
