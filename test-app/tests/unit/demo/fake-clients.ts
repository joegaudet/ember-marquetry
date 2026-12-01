import type Anthropic from '@anthropic-ai/sdk'
import type OpenAI from 'openai'
import type {
  AnthropicClient,
  ClientFactories,
  ClientOptions,
  OpenAIClient,
} from 'test-app/demo/providers'

type AnthropicStream = ReturnType<AnthropicClient['messages']['stream']>
type OpenAIChunks = AsyncIterable<OpenAI.ChatCompletionChunk>

/** What a fake Anthropic client sends for one request. */
export type AnthropicScript = (signal: AbortSignal | undefined) => AnthropicStream
/** What a fake OpenAI client sends for one request: chunks, or an error. */
export type OpenAIScript = (signal: AbortSignal | undefined) => Promise<OpenAIChunks>

/**
 * Client factories for tests: no network. Each fake records the options of the client and the
 * body of each request, and answers with its script.
 */
export class FakeClients implements ClientFactories {
  anthropicOptions: ClientOptions[] = []
  openaiOptions: ClientOptions[] = []
  anthropicCalls: { body: Anthropic.MessageStreamParams; signal?: AbortSignal | undefined }[] = []
  openaiCalls: {
    body: OpenAI.ChatCompletionCreateParamsStreaming
    signal?: AbortSignal | undefined
  }[] = []

  constructor(readonly scripts: { anthropic?: AnthropicScript; openai?: OpenAIScript }) {}

  anthropic = (options: ClientOptions): AnthropicClient => {
    this.anthropicOptions.push(options)
    return {
      messages: {
        stream: (body, request) => {
          this.anthropicCalls.push({ body, signal: request?.signal })
          return this.scripts.anthropic!(request?.signal)
        },
      },
    }
  }

  openai = (options: ClientOptions): OpenAIClient => {
    this.openaiOptions.push(options)
    return {
      chat: {
        completions: {
          create: (body, request) => {
            this.openaiCalls.push({ body, signal: request?.signal })
            return this.scripts.openai!(request?.signal)
          },
        },
      },
    }
  }
}

/** Waits until the signal aborts. */
const aborted = (signal: AbortSignal | undefined) =>
  new Promise<void>(resolve => {
    if (!signal || signal.aborted) return resolve()
    signal.addEventListener('abort', () => resolve(), { once: true })
  })

export interface ScriptOptions {
  /** Waits for the abort after the deltas, as a slow model does. */
  hang?: boolean
  /** Waits for this promise before each delta. */
  gate?: () => Promise<void>
}

/** An Anthropic stream of text deltas, then a message with this stop reason. */
export function anthropicText(
  deltas: string[],
  stopReason: Anthropic.StopReason = 'end_turn',
  options: ScriptOptions = {},
): AnthropicScript {
  return signal => ({
    async *[Symbol.asyncIterator]() {
      yield {
        type: 'content_block_start',
        index: 0,
        content_block: { type: 'text', text: '', citations: null },
      }
      for (const text of deltas) {
        await options.gate?.()
        yield { type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text } }
      }
      if (options.hang) await aborted(signal)
    },
    finalMessage: () => Promise.resolve({ stop_reason: stopReason }),
  })
}

/** An Anthropic client that answers with an HTTP error, as the SDK throws it. */
export function anthropicError(status: number, message: string): AnthropicScript {
  const error = () => Object.assign(new Error(message), { status })
  return () => ({
    [Symbol.asyncIterator]: () => ({ next: () => Promise.reject(error()) }),
    finalMessage: () => Promise.reject(error()),
  })
}

let chunkId = 0
const chunk = (
  delta: OpenAI.ChatCompletionChunk.Choice.Delta,
  finish: OpenAI.ChatCompletionChunk.Choice['finish_reason'] = null,
): OpenAI.ChatCompletionChunk => ({
  id: `chunk-${++chunkId}`,
  object: 'chat.completion.chunk',
  created: 0,
  model: 'fake',
  choices: [{ index: 0, delta, finish_reason: finish }],
})

/** A stream of chat completion chunks with these deltas. */
export function openaiText(
  deltas: string[],
  end: { refusal?: string; finish?: OpenAI.ChatCompletionChunk.Choice['finish_reason'] } = {},
  options: ScriptOptions = {},
): OpenAIScript {
  return signal =>
    Promise.resolve({
      async *[Symbol.asyncIterator]() {
        yield chunk({ role: 'assistant', content: '' })
        for (const content of deltas) {
          await options.gate?.()
          yield chunk({ content })
        }
        if (end.refusal) yield chunk({ refusal: end.refusal })
        if (options.hang) await aborted(signal)
        yield chunk({}, end.finish ?? 'stop')
      },
    })
}
