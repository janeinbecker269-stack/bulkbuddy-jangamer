import react from '@vitejs/plugin-react'
import { createHash } from 'node:crypto'
import { readFileSync, readdirSync } from 'node:fs'
import { defineConfig, type Plugin } from 'vite'
import { viteSingleFile } from 'vite-plugin-singlefile'

/** Trägt alle Dateien der fertigen App in den Service Worker ein, damit sie offline startet. */
function offline(): Plugin {
  return {
    name: 'offline',
    apply: 'build',
    generateBundle(_, bundle) {
      const statics = readdirSync('public')
      const files = ['./', 'index.html', ...Object.keys(bundle).filter((f) => f !== 'index.html'), ...statics]
      const hash = createHash('sha256')
      for (const f of Object.values(bundle)) hash.update(f.type === 'chunk' ? f.code : f.source)
      hash.update(readFileSync('index.html'))
      for (const f of statics) hash.update(readFileSync(`public/${f}`))
      const source = readFileSync('src/sw.js', 'utf8')
        .replace('__VERSION__', hash.digest('hex').slice(0, 12))
        .replace('"__FILES__"', JSON.stringify([...new Set(files)]))
      this.emitFile({ type: 'asset', fileName: 'sw.js', source })
    },
  }
}

/** Erlaubt der veröffentlichten App nur Verbindungen, die sie wirklich braucht. */
function contentPolicy(): Plugin {
  const rules = [
    "default-src 'self'",
    "script-src 'self' 'wasm-unsafe-eval'",
    "style-src 'self' 'unsafe-inline'",
    "img-src 'self' data: blob:",
    "connect-src 'self' https://world.openfoodfacts.org https://api.anthropic.com",
    "object-src 'none'",
    "base-uri 'none'",
    "form-action 'none'",
  ]
  return {
    name: 'content-policy',
    apply: 'build',
    transformIndexHtml: () => [{ tag: 'meta', attrs: { 'http-equiv': 'Content-Security-Policy', content: rules.join('; ') }, injectTo: 'head-prepend' }],
  }
}

export default defineConfig(({ mode }) => {
  const single = mode === 'single'
  return {
    base: './',
    publicDir: single ? false : 'public',
    json: { stringify: true },
    define: { __SINGLE_FILE__: JSON.stringify(single) },
    build: { outDir: single ? 'dist-single' : 'dist', chunkSizeWarningLimit: 1500 },
    plugins: [react(), ...(single ? [viteSingleFile()] : [contentPolicy(), offline()])],
  }
})
