import { injectTraceContext } from '@ember-marquetry/core'

/** A response whose status is not in the 200 range. */
export class HttpError extends Error {
  override name = 'HttpError'
  constructor(
    readonly status: number,
    readonly statusText: string,
    readonly body: string,
  ) {
    super(`The request failed with status ${status}${statusText ? ` ${statusText}` : ''}`)
  }
}

export interface SseEvent {
  event: string
  data: string
  id?: string
}

/** Decodes a byte stream to text chunks. It releases the stream when the reader stops. */
export async function* readText(stream: ReadableStream<Uint8Array>): AsyncGenerator<string> {
  const reader = stream.getReader()
  const decoder = new TextDecoder()
  let finished = false
  try {
    for (;;) {
      const { done, value } = await reader.read()
      if (done) {
        finished = true
        break
      }
      const text = decoder.decode(value, { stream: true })
      if (text !== '') yield text
    }
    const rest = decoder.decode()
    if (rest !== '') yield rest
  } finally {
    if (!finished) await reader.cancel().catch(() => {})
    reader.releaseLock()
  }
}

/** Parses Server-Sent Events from text chunks. An event with no data does not go out. */
export async function* parseSse(chunks: AsyncIterable<string>): AsyncGenerator<SseEvent> {
  let buffer = ''
  let first = true
  let event = 'message'
  let id: string | undefined
  let data: string[] = []

  function* line(text: string): Generator<SseEvent> {
    if (text === '') {
      if (data.length > 0) {
        yield id === undefined
          ? { event, data: data.join('\n') }
          : { event, data: data.join('\n'), id }
      }
      event = 'message'
      id = undefined
      data = []
      return
    }
    if (text.startsWith(':')) return
    const colon = text.indexOf(':')
    const field = colon === -1 ? text : text.slice(0, colon)
    let value = colon === -1 ? '' : text.slice(colon + 1)
    if (value.startsWith(' ')) value = value.slice(1)
    if (field === 'data') data.push(value)
    else if (field === 'event') event = value
    else if (field === 'id') id = value
  }

  for await (let chunk of chunks) {
    if (first) {
      first = false
      if (chunk.startsWith('﻿')) chunk = chunk.slice(1)
    }
    buffer += chunk
    for (;;) {
      const end = buffer.search(/\r\n|\n|\r/)
      // A lone "\r" at the end of the buffer can be the first half of "\r\n".
      if (end === -1 || (buffer[end] === '\r' && end === buffer.length - 1)) break
      const text = buffer.slice(0, end)
      buffer = buffer.slice(end + (buffer.startsWith('\r\n', end) ? 2 : 1))
      yield* line(text)
    }
  }
  if (buffer !== '') yield* line(buffer.replace(/\r$/, ''))
  yield* line('')
}

export interface StreamFromOptions extends Omit<RequestInit, 'signal'> {
  /** Default: the global `fetch`. */
  fetch?: (input: string | URL | Request, init?: RequestInit) => Promise<Response>
  /** `auto` reads SSE when the content type is `text/event-stream`. Default: `auto`. */
  format?: 'auto' | 'jsonl' | 'sse'
}

/**
 * Makes a stream source for an endpoint. Each call of the source makes one request. A JSONL
 * body goes out unchanged. An SSE body gives one line for each event, and stops at `[DONE]`.
 */
export function streamFrom(
  input: string | URL | Request,
  options: StreamFromOptions = {},
): (signal: AbortSignal) => AsyncGenerator<string> {
  const { fetch: fetcher = globalThis.fetch, format = 'auto', ...init } = options

  return async function* (signal) {
    // The trace context of the active span goes in the headers of the request (W3C
    // `traceparent`). With no OpenTelemetry SDK in the page, the request does not change.
    const given = init.headers ?? (input instanceof Request ? input.headers : undefined)
    const headers = injectTraceContext(given)
    const response = await fetcher(
      input,
      headers === given ? { ...init, signal } : { ...init, headers, signal },
    )
    if (!response.ok) {
      const text = await response.text().catch(() => '')
      throw new HttpError(response.status, response.statusText, text)
    }
    if (!response.body) return
    const type = response.headers.get('content-type') ?? ''
    const sse = format === 'sse' || (format === 'auto' && type.includes('text/event-stream'))
    if (!sse) {
      yield* readText(response.body)
      return
    }
    for await (const event of parseSse(readText(response.body))) {
      if (event.data === '[DONE]') return
      yield event.data + '\n'
    }
  }
}

export { guardRun, jsonlTransport, lastUserText, type JsonlTransportOptions } from './transport'
