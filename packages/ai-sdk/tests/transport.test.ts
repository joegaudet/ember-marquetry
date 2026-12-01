import { addUserMessage, emptyThread } from '@ember-marquetry/core'
import { describe, expect, it } from 'vitest'
import { aiSdkTransport } from '../src/index'

const encoder = new TextEncoder()

function sse(parts: unknown[]) {
  const text = parts.map(part => `data: ${JSON.stringify(part)}\n\n`).join('') + 'data: [DONE]\n\n'
  return new Response(
    new ReadableStream<Uint8Array>({
      start(controller) {
        controller.enqueue(encoder.encode(text))
        controller.close()
      },
    }),
    { headers: { 'content-type': 'text/event-stream', 'x-vercel-ai-ui-message-stream': 'v1' } },
  )
}

async function collect<T>(source: AsyncIterable<T>): Promise<T[]> {
  const out: T[] = []
  for await (const item of source) out.push(item)
  return out
}

describe('aiSdkTransport', () => {
  it('posts the UI messages, and reads the UI message stream', async () => {
    let request: { url: string; init: RequestInit } | undefined
    const transport = aiSdkTransport('/api/chat', {
      chatId: 'chat-1',
      body: { model: 'x' },
      fetch: async (url, init) => {
        request = { url: String(url), init: init! }
        return sse([
          { type: 'start', messageId: 'm1' },
          { type: 'text-start', id: 't1' },
          { type: 'text-delta', id: 't1', delta: 'Hello' },
          { type: 'text-end', id: 't1' },
          { type: 'data-spec', id: 'main', data: { op: 'add', path: '/root', value: 'a' } },
          { type: 'finish' },
        ])
      },
    })
    const thread = addUserMessage(emptyThread(), 'Hi', 'u1')
    const events = await collect(transport.send(thread, new AbortController().signal))

    expect(request!.url).toBe('/api/chat')
    expect(request!.init.method).toBe('POST')
    expect(new Headers(request!.init.headers).get('content-type')).toBe('application/json')
    expect(JSON.parse(String(request!.init.body))).toEqual({
      model: 'x',
      id: 'chat-1',
      trigger: 'submit-message',
      messages: [{ id: 'u1', role: 'user', parts: [{ type: 'text', text: 'Hi', state: 'done' }] }],
    })
    expect(events).toEqual([
      { type: 'run-start', messageId: 'm1' },
      { type: 'text', messageId: 't1', delta: 'Hello' },
      { type: 'spec', surfaceId: 'main', op: { op: 'add', path: '/root', value: 'a' } },
      { type: 'finish' },
    ])
  })

  it('gives an error event for a failed request', async () => {
    const transport = aiSdkTransport('/api/chat', {
      chatId: 'c',
      fetch: async () => new Response('', { status: 401, statusText: 'Unauthorized' }),
    })
    const events = await collect(
      transport.send(addUserMessage(emptyThread(), 'Hi'), new AbortController().signal),
    )
    expect(events).toEqual([
      { type: 'error', message: 'The request failed with status 401 Unauthorized' },
    ])
  })
})
