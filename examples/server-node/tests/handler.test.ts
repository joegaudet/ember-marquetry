import { createServer, type Server } from 'node:http'
import type { AddressInfo } from 'node:net'
import { afterEach, describe, expect, it } from 'vitest'
import { defineCatalog } from '@ember-marquetry/core'
import { z } from 'zod'
import { createUiHandler, type UiClient, type UiStreamEvent } from '../src/handler.ts'

const catalog = defineCatalog({
  components: { Text: { description: 'A line of text.', props: z.object({ text: z.string() }) } },
})

interface Call {
  body: Record<string, unknown>
  signal?: AbortSignal
}

const delta = (text: string): UiStreamEvent => ({
  type: 'content_block_delta',
  delta: { type: 'text_delta', text },
})

/** A client that plays a script, so no test calls the API. */
function fakeClient(
  script: (call: Call) => AsyncGenerator<UiStreamEvent>,
  stopReason: string | null = 'end_turn',
): { client: UiClient; calls: Call[] } {
  const calls: Call[] = []
  const client: UiClient = {
    beta: {
      messages: {
        stream(body, options) {
          const call: Call = {
            body: body as unknown as Record<string, unknown>,
            signal: options?.signal,
          }
          calls.push(call)
          const events = script(call)
          return {
            [Symbol.asyncIterator]: () => events,
            finalMessage: async () => ({ stop_reason: stopReason }),
          }
        },
      },
    },
  }
  return { client, calls }
}

let server: Server | undefined
afterEach(() => new Promise<void>(done => (server ? server.close(() => done()) : done())))

async function serve(client: UiClient): Promise<string> {
  server = createServer(createUiHandler({ catalog, client }))
  await new Promise<void>(done => server!.listen(0, '127.0.0.1', done))
  return `http://127.0.0.1:${(server!.address() as AddressInfo).port}`
}

const post = (url: string, body: unknown, init: RequestInit = {}) =>
  fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: typeof body === 'string' ? body : JSON.stringify(body),
    ...init,
  })

describe('createUiHandler', () => {
  it('refuses a body that is not application/json, so a browser must send a preflight', async () => {
    const { client, calls } = fakeClient(async function* () {})
    const response = await post(
      await serve(client),
      { prompt: 'A greeting' },
      {
        headers: { 'content-type': 'text/plain' },
      },
    )
    expect(response.status).toBe(415)
    expect(calls).toHaveLength(0)
  })

  it('streams the text of the model as the response body', async () => {
    const { client } = fakeClient(async function* () {
      yield delta('{"op":"add","path":"/root",')
      yield delta('"value":"a"}\n')
    })
    const response = await post(await serve(client), { prompt: 'A greeting' })
    expect(response.status).toBe(200)
    expect(response.headers.get('content-type')).toContain('application/jsonl')
    expect(await response.text()).toBe('{"op":"add","path":"/root","value":"a"}\n')
  })

  it('sends the catalog prompt as a cached system prompt, and the prompt of the user', async () => {
    const { client, calls } = fakeClient(async function* () {
      yield delta('x')
    })
    await (await post(await serve(client), { prompt: 'A greeting' })).text()
    expect(calls[0]!.body).toMatchObject({
      model: 'claude-opus-5-5',
      system: [{ type: 'text', text: catalog.prompt(), cache_control: { type: 'ephemeral' } }],
      messages: [{ role: 'user', content: 'A greeting' }],
    })
  })

  it('gives the current spec to the model when the request has one', async () => {
    const { client, calls } = fakeClient(async function* () {
      yield delta('x')
    })
    const spec = { root: 'a', elements: { a: { type: 'Text', props: { text: 'Hi' } } }, state: {} }
    await (await post(await serve(client), { prompt: 'Make it louder', spec })).text()
    const content = (calls[0]!.body.messages as { content: string }[])[0]!.content
    expect(content).toContain('Make it louder')
    expect(content).toContain(JSON.stringify(spec))
  })

  it('ignores the events that are not text', async () => {
    const { client } = fakeClient(async function* () {
      yield { type: 'content_block_delta', delta: { type: 'thinking_delta', thinking: 'Hm' } }
      yield { type: 'message_start' }
      yield delta('ok')
    })
    expect(await (await post(await serve(client), { prompt: 'x' })).text()).toBe('ok')
  })

  it('refuses a method that is not POST', async () => {
    const { client } = fakeClient(async function* () {})
    const response = await fetch(await serve(client))
    expect(response.status).toBe(405)
    expect(response.headers.get('allow')).toBe('POST')
  })

  it('refuses a body that is not JSON, and a body with no prompt', async () => {
    const { client, calls } = fakeClient(async function* () {})
    const url = await serve(client)
    expect((await post(url, '{nope')).status).toBe(400)
    expect((await post(url, { prompt: '  ' })).status).toBe(400)
    expect((await post(url, { prompt: 7 })).status).toBe(400)
    expect(calls).toHaveLength(0)
  })

  it('refuses a body that is too large', async () => {
    const { client } = fakeClient(async function* () {})
    const response = await post(await serve(client), { prompt: 'x'.repeat(300_000) })
    expect(response.status).toBe(413)
  })

  it('answers 502 when the model call fails before the first text', async () => {
    const { client } = fakeClient(async function* () {
      throw new Error('upstream secret detail')
    })
    const response = await post(await serve(client), { prompt: 'x' })
    expect(response.status).toBe(502)
    const body = await response.text()
    expect(JSON.parse(body)).toEqual({ error: 'The model request failed' })
    expect(body).not.toContain('secret')
  })

  it('answers 422 when the model refuses and gives no text', async () => {
    const { client } = fakeClient(async function* () {}, 'refusal')
    const response = await post(await serve(client), { prompt: 'x' })
    expect(response.status).toBe(422)
    expect(await response.json()).toEqual({ error: 'The model refused the request' })
  })

  it('breaks the response when the model call fails after the first text', async () => {
    const { client } = fakeClient(async function* () {
      yield delta('{"op":')
      throw new Error('dropped')
    })
    const url = await serve(client)
    // The break shows as a failed request or as a failed body, by how much the server sent.
    await expect(post(url, { prompt: 'x' }).then(response => response.text())).rejects.toThrow()
  })

  it('aborts the model call when the client goes away', async () => {
    let release = () => {}
    const { client, calls } = fakeClient(async function* (call) {
      yield delta('first')
      await new Promise<void>(done => {
        release = done
        call.signal?.addEventListener('abort', () => done())
      })
    })
    const controller = new AbortController()
    const response = await post(await serve(client), { prompt: 'x' }, { signal: controller.signal })
    const reader = response.body!.getReader()
    await reader.read()
    controller.abort()
    await expect.poll(() => calls[0]!.signal?.aborted).toBe(true)
    release()
  })
})
