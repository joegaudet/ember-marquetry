import Anthropic from '@anthropic-ai/sdk'
import OpenAI from 'openai'
import { OPENROUTER_API } from './openrouter'

/** The providers that the own-key mode can call from the browser. */
export type ProviderId = 'anthropic' | 'openai' | 'openrouter' | 'compatible'

export interface Provider {
  id: ProviderId
  label: string
  /** The model that the field starts with. Empty: the visitor types one. */
  model: string
  /** The placeholder of the model field. */
  modelHint: string
  /** True when the visitor gives the base URL of the endpoint. */
  needsBaseURL: boolean
}

export const PROVIDERS: readonly Provider[] = [
  {
    id: 'anthropic',
    label: 'Anthropic',
    model: 'claude-opus-5-5',
    modelHint: 'claude-opus-5-5',
    needsBaseURL: false,
  },
  // The model name is the one in the README of the `openai` package.
  { id: 'openai', label: 'OpenAI', model: 'gpt-5.5', modelHint: 'gpt-5.5', needsBaseURL: false },
  // No model to start with: the list of models comes from OpenRouter when the page runs.
  {
    id: 'openrouter',
    label: 'OpenRouter',
    model: '',
    modelHint: 'A model id from the list, for example one that ends in :free',
    needsBaseURL: false,
  },
  {
    id: 'compatible',
    label: 'OpenAI-compatible',
    model: '',
    modelHint: 'The model name that the endpoint uses',
    needsBaseURL: true,
  },
]

/** The options of an SDK client. The key goes only to the client of the selected provider. */
export interface ClientOptions {
  apiKey: string
  baseURL?: string
  dangerouslyAllowBrowser: true
}

/** The part of the Anthropic client that the demo uses. */
export interface AnthropicClient {
  messages: {
    stream(
      body: Anthropic.MessageStreamParams,
      options?: { signal?: AbortSignal },
    ): AsyncIterable<Anthropic.MessageStreamEvent> & {
      finalMessage(): Promise<Pick<Anthropic.Message, 'stop_reason'>>
    }
  }
}

/** The part of the OpenAI client that the demo uses. */
export interface OpenAIClient {
  chat: {
    completions: {
      create(
        body: OpenAI.ChatCompletionCreateParamsStreaming,
        options?: { signal?: AbortSignal },
      ): PromiseLike<AsyncIterable<OpenAI.ChatCompletionChunk>>
    }
  }
}

/** Makes the SDK clients. Tests give fakes, so no test calls a model. */
export interface ClientFactories {
  anthropic(options: ClientOptions): AnthropicClient
  openai(options: ClientOptions): OpenAIClient
}

export const sdkClients: ClientFactories = {
  anthropic: options => new Anthropic(options),
  openai: options => new OpenAI(options),
}

export interface ProviderRequest {
  provider: ProviderId
  apiKey: string
  model: string
  /** Only for the OpenAI-compatible provider. OpenRouter has its own. */
  baseURL: string
  /** The system prompt: `catalog.prompt()`. */
  system: string
  prompt: string
}

/** A problem with the answer of the model, with a message for the visitor. */
export class ProviderError extends Error {}

// Opus 5.5 can write up to 128K tokens. A stream has no request timeout, so it can ask for much.
const MAX_TOKENS = 64000

async function* anthropicText(
  client: AnthropicClient,
  request: ProviderRequest,
  signal: AbortSignal,
): AsyncGenerator<string> {
  const stream = client.messages.stream(
    {
      model: request.model,
      max_tokens: MAX_TOKENS,
      system: request.system,
      messages: [{ role: 'user', content: request.prompt }],
    },
    { signal },
  )
  for await (const event of stream) {
    if (event.type === 'content_block_delta' && event.delta.type === 'text_delta') {
      yield event.delta.text
    }
  }
  const message = await stream.finalMessage()
  if (message.stop_reason === 'refusal') {
    throw new ProviderError('The model refused this prompt. Try another prompt.')
  }
}

async function* openaiText(
  client: OpenAIClient,
  request: ProviderRequest,
  signal: AbortSignal,
): AsyncGenerator<string> {
  const stream = await client.chat.completions.create(
    {
      model: request.model,
      stream: true,
      // `system`, not `developer`: many OpenAI-compatible servers know only `system`.
      messages: [
        { role: 'system', content: request.system },
        { role: 'user', content: request.prompt },
      ],
    },
    { signal },
  )
  for await (const chunk of stream) {
    const choice = chunk.choices[0]
    if (!choice) continue
    if (choice.delta.refusal) {
      throw new ProviderError(`The model refused this prompt: ${choice.delta.refusal}`)
    }
    if (choice.delta.content) yield choice.delta.content
    if (choice.finish_reason === 'content_filter') {
      throw new ProviderError('The content filter of the provider stopped the answer.')
    }
  }
}

function openaiOptions(request: ProviderRequest): ClientOptions {
  const options = { apiKey: request.apiKey, dangerouslyAllowBrowser: true } as const
  if (request.provider === 'compatible') return { ...options, baseURL: request.baseURL.trim() }
  if (request.provider === 'openrouter') return { ...options, baseURL: OPENROUTER_API }
  return options
}

/**
 * A source for `Generation.run`: it calls the selected provider from the browser and yields
 * the text deltas of the answer. The abort signal of the run stops the request. The source runs
 * one time: `Generation` keeps it, so it lets go of the request, and of the key, when it starts.
 */
export function providerSource(first: ProviderRequest, clients: ClientFactories = sdkClients) {
  let pending: ProviderRequest | undefined = first
  return async function* (signal: AbortSignal): AsyncGenerator<string> {
    const request = pending
    pending = undefined
    if (!request) throw new ProviderError('This request ran already. Start a new run.')
    let text = false
    const chunks =
      request.provider === 'anthropic'
        ? anthropicText(
            clients.anthropic({ apiKey: request.apiKey, dangerouslyAllowBrowser: true }),
            request,
            signal,
          )
        : openaiText(clients.openai(openaiOptions(request)), request, signal)
    for await (const chunk of chunks) {
      text = true
      yield chunk
    }
    if (!text && !signal.aborted) {
      throw new ProviderError('The model sent an empty answer. Try again.')
    }
  }
}

/** A message for the visitor. It never contains the key: the SDKs do not put it in errors. */
export function describeError(error: unknown): string {
  if (error instanceof ProviderError) return error.message
  const status = (error as { status?: unknown } | null)?.status
  const message = error instanceof Error ? error.message : String(error)
  if (typeof status === 'number') return `The provider answered with HTTP ${status}: ${message}`
  return `The request failed: ${message}`
}
