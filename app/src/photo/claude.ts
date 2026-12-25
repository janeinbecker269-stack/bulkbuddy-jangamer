import Anthropic from '@anthropic-ai/sdk'
import { ESTIMATE_SCHEMA, estimatePrompt, parseEstimate, type Estimate } from '../core/estimate'

/** Schickt das Foto direkt vom Gerät an die Claude-API, mit dem Schlüssel des Nutzers.
 *  Dass der Schlüssel im Browser liegt, ist hier in Ordnung: Es ist sein eigener, auf seinem Gerät. */
export async function estimatePhoto(key: string, base64: string, note: string, signal: AbortSignal): Promise<Estimate> {
  const client = new Anthropic({ apiKey: key, dangerouslyAllowBrowser: true, maxRetries: 1, timeout: 90_000 })
  let response
  try {
    response = await client.beta.messages.create(
      {
        model: 'claude-opus-5-6',
        max_tokens: 16_000,
        betas: ['server-side-fallback-2026-07-01'],
        fallbacks: 'default',
        output_config: { effort: 'medium', format: { type: 'json_schema', schema: ESTIMATE_SCHEMA } },
        messages: [
          {
            role: 'user',
            content: [
              { type: 'image', source: { type: 'base64', media_type: 'image/jpeg', data: base64 } },
              { type: 'text', text: estimatePrompt(note) },
            ],
          },
        ],
      },
      { signal },
    )
  } catch (e) {
    throw new Error(explain(e))
  }
  if (response.stop_reason !== 'end_turn') throw new Error('Die KI hat keine brauchbare Antwort geliefert. Bitte noch mal versuchen.')
  return parseEstimate(response.content.map((b) => (b.type === 'text' ? b.text : '')).join(''))
}

function explain(e: unknown): string {
  if (e instanceof Anthropic.AuthenticationError) return 'Dein API-Schlüssel wird nicht angenommen. Prüfe ihn im Profil unter „Foto-Scanner“.'
  if (e instanceof Anthropic.PermissionDeniedError) return 'Dein API-Schlüssel darf diese Funktion nicht nutzen.'
  if (e instanceof Anthropic.RateLimitError) return 'Gerade zu viele Anfragen oder dein Limit ist erreicht. Warte kurz und versuche es noch mal.'
  if (e instanceof Anthropic.BadRequestError)
    return /credit|billing/i.test(e.message) ? 'Dein API-Guthaben ist aufgebraucht.' : 'Die Anfrage wurde abgelehnt. Versuche ein anderes Foto.'
  if (e instanceof Anthropic.APIConnectionError) return 'Keine Verbindung. Bist du offline?'
  return 'Der KI-Dienst ist gerade nicht erreichbar. Bitte später noch mal versuchen.'
}
