import type { Catalog, Spec } from '@ember-marquetry/core'

/** The stream events that the example reads. The Anthropic SDK sends more types. */
export interface UiStreamEvent {
  type: string
  delta?: object
}

export type Effort = 'low' | 'medium' | 'high' | 'xhigh' | 'max'

export interface UiRequestBody {
  model: string
  max_tokens: number
  betas: string[]
  fallbacks: 'default'
  output_config: { effort: Effort }
  system: { type: 'text'; text: string; cache_control: { type: 'ephemeral' } }[]
  messages: { role: 'user'; content: string }[]
}

/** The part of the Anthropic client that the example uses. `new Anthropic()` fits it. */
export interface UiClient {
  beta: {
    messages: {
      stream(
        body: UiRequestBody,
        options?: { signal?: AbortSignal },
      ): AsyncIterable<UiStreamEvent> & {
        finalMessage(): Promise<{ stop_reason: string | null }>
      }
    }
  }
}

export interface StreamSpecOptions {
  client: UiClient
  catalog: Catalog
  prompt: string
  /** The current spec. With it, the model writes only the patches that change it. */
  spec?: Spec
  /** Default: `claude-opus-5-5`. */
  model?: string
  /** Default: `medium`. */
  effort?: Effort
  /** More rules for the model, added to the catalog prompt. */
  rules?: readonly string[]
  signal?: AbortSignal
}

/** The model refused the request and gave no text. */
export class ModelRefusedError extends Error {
  override name = 'ModelRefusedError'
}

/** The model gave no text. */
export class ModelEmptyError extends Error {
  override name = 'ModelEmptyError'
}

/** The text of a text delta event. Other events give `undefined`. */
function textOf(event: UiStreamEvent): string | undefined {
  if (event.type !== 'content_block_delta') return undefined
  const delta = event.delta as { type?: unknown; text?: unknown } | undefined
  return delta?.type === 'text_delta' && typeof delta.text === 'string' ? delta.text : undefined
}

/**
 * Asks Claude for a spec with the catalog prompt, and gives each chunk of JSONL patches. When
 * no text arrives, it raises `ModelRefusedError` or `ModelEmptyError`.
 */
export async function* streamSpec(options: StreamSpecOptions): AsyncGenerator<string> {
  const { client, catalog, prompt, spec } = options
  // The system prompt is the same bytes for each request, so the API can cache it.
  const system = catalog.prompt({ rules: options.rules })
  const content = spec
    ? `${prompt}\n\nThe current spec follows. Write only the patches that change it.\n${JSON.stringify(spec)}`
    : prompt
  const stream = client.beta.messages.stream(
    {
      model: options.model ?? 'claude-opus-5-5',
      max_tokens: 64000,
      // A refused request runs again on a fallback model in the same call.
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
      output_config: { effort: options.effort ?? 'medium' },
      system: [{ type: 'text', text: system, cache_control: { type: 'ephemeral' } }],
      messages: [{ role: 'user', content }],
    },
    { signal: options.signal },
  )
  let started = false
  for await (const event of stream) {
    const text = textOf(event)
    if (text === undefined) continue
    started = true
    yield text
  }
  if (started) return
  const { stop_reason } = await stream.finalMessage()
  if (stop_reason === 'refusal') throw new ModelRefusedError('The model refused the request')
  throw new ModelEmptyError('The model gave no text')
}
