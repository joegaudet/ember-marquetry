import { afterEach, describe, expect, it } from 'vitest'
import { addUserMessage, emptyThread, startRunSpan, traceAgentRun } from '@ember-marquetry/core'
import { jsonlTransport, streamFrom } from '../src/index'
import { recordSpans, stopRecording } from '../../core/tests/support/otel'

type Seen = { input?: string | URL | Request; init?: RequestInit }

const respond = (seen: Seen) => async (input: string | URL | Request, init?: RequestInit) => {
  Object.assign(seen, { input, init })
  return new Response('{"op":"add","path":"/root","value":"main"}\n')
}

async function collect<T>(source: AsyncIterable<T>): Promise<T[]> {
  const out: T[] = []
  for await (const item of source) out.push(item)
  return out
}

const signal = () => new AbortController().signal

afterEach(stopRecording)

describe('streamFrom with OpenTelemetry', () => {
  it('sends traceparent of the run span that is active when the request starts', async () => {
    const recorder = recordSpans()
    const seen: Seen = {}
    const source = streamFrom('/api/ui', {
      headers: { 'x-test': '1' },
      fetch: respond(seen),
    })
    const run = startRunSpan('generation')
    const chunks = source(signal())
    // The request starts in the first step of the stream.
    const first = run.active(() => chunks.next())
    await first
    await collect(chunks)
    run.end('done')
    const { traceId, spanId } = recorder.named('marquetry.run').spanContext()
    const headers = new Headers(seen.init?.headers)
    expect(headers.get('traceparent')).toBe(`00-${traceId}-${spanId}-01`)
    expect(headers.get('x-test')).toBe('1')
  })

  it('keeps the headers of a Request when it adds traceparent', async () => {
    recordSpans()
    const seen: Seen = {}
    const request = new Request('https://example.test/api/ui', { headers: { 'x-test': '1' } })
    const source = streamFrom(request, { fetch: respond(seen) })
    const run = startRunSpan('generation')
    const chunks = source(signal())
    await run.active(() => chunks.next())
    run.end('done')
    const headers = new Headers(seen.init?.headers)
    expect(headers.get('traceparent')).toMatch(/^00-[0-9a-f]{32}-[0-9a-f]{16}-01$/)
    expect(headers.get('x-test')).toBe('1')
  })

  it('sends traceparent of the run for a chat transport', async () => {
    const recorder = recordSpans()
    const seen: Seen = {}
    const transport = jsonlTransport('/api/ui', { fetch: respond(seen) })
    const thread = addUserMessage(emptyThread(), 'A dashboard')
    const events = await collect(traceAgentRun(transport.send(thread, signal())))
    expect(events.map(event => event.type)).toEqual(['run-start', 'spec', 'finish'])
    const { traceId, spanId } = recorder.named('marquetry.run').spanContext()
    expect(new Headers(seen.init?.headers).get('traceparent')).toBe(`00-${traceId}-${spanId}-01`)
    // The wire format does not change: the body has no trace context.
    expect(JSON.parse(String(seen.init?.body))).toEqual({ prompt: 'A dashboard' })
  })

  it('changes nothing with no provider: no header, and the same request options', async () => {
    const seen: Seen = {}
    const headers = { 'x-test': '1' }
    await collect(streamFrom('/api/ui', { headers, fetch: respond(seen) })(signal()))
    expect(seen.init?.headers).toBe(headers)
    const bare: Seen = {}
    await collect(streamFrom('/api/ui', { fetch: respond(bare) })(signal()))
    expect(bare.init).not.toHaveProperty('headers')
  })
})
