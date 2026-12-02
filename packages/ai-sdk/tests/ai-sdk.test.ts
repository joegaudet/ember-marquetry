import type { AgentEvent } from '@ember-marquetry/core'
import { describe, expect, it } from 'vitest'
import { aiSdkEvents, createAiSdkReader } from '../src/index'

const read = (
  parts: unknown[],
  options?: Parameters<typeof createAiSdkReader>[0],
): AgentEvent[] => {
  const reader = createAiSdkReader(options)
  return parts.flatMap(part => reader.push(part))
}
const add = { op: 'add', path: '/root', value: 'a' }

describe('createAiSdkReader', () => {
  it('converts the start, the text and the end of a message', () => {
    expect(
      read([
        { type: 'start', messageId: 'm1' },
        { type: 'text-start', id: 't1' },
        { type: 'text-delta', id: 't1', delta: 'Hel' },
        { type: 'text-delta', id: 't1', delta: 'lo' },
        { type: 'text-end', id: 't1' },
        { type: 'finish' },
      ]),
    ).toEqual([
      { type: 'run-start', messageId: 'm1' },
      { type: 'text', messageId: 't1', delta: 'Hel' },
      { type: 'text', messageId: 't1', delta: 'lo' },
      { type: 'finish' },
    ])
  })

  it('converts reasoning', () => {
    expect(read([{ type: 'reasoning-delta', id: 'r1', delta: 'Hm' }])).toEqual([
      { type: 'reasoning', messageId: 'r1', delta: 'Hm' },
    ])
  })

  it('converts a data-spec part to spec patches, and uses the part id as the surface', () => {
    expect(
      read([
        { type: 'data-spec', data: add },
        { type: 'data-spec', id: 'side', data: [add, { op: 'remove', path: '/root' }] },
      ]),
    ).toEqual([
      { type: 'spec', surfaceId: 'main', op: add },
      { type: 'spec', surfaceId: 'side', op: add },
      { type: 'spec', surfaceId: 'side', op: { op: 'remove', path: '/root' } },
    ])
  })

  it('reads the spec from a part name that the caller sets', () => {
    expect(read([{ type: 'data-ui', data: add }], { specPart: 'ui' })).toEqual([
      { type: 'spec', surfaceId: 'main', op: add },
    ])
  })

  // An `error` ends the run, and the reply splits in two. A problem in one part is not a failed run.
  it('reports a spec part that is not a patch as a stream-error, and does not end the run', () => {
    expect(read([{ type: 'data-spec', data: { hello: 1 } }])).toEqual([
      {
        type: 'data',
        name: 'stream-error',
        data: { message: 'A data-spec part does not hold patch operations' },
      },
    ])
  })

  it('reports a mixed line that is not a valid patch as a stream-error', () => {
    const events = read(
      [
        { type: 'text-delta', id: 't1', delta: '{"op":"add","path":3}\nDone' },
        { type: 'text-end', id: 't1' },
      ],
      { mixed: true },
    )
    expect(events.some(event => event.type === 'error')).toBe(false)
    expect(events).toContainEqual(expect.objectContaining({ type: 'data', name: 'stream-error' }))
  })

  it('gives the other data parts as data', () => {
    expect(read([{ type: 'data-weather', id: 'w1', data: { temp: 20 }, transient: true }])).toEqual(
      [{ type: 'data', name: 'weather', id: 'w1', data: { temp: 20 }, transient: true }],
    )
  })

  it('converts the parts of a tool call', () => {
    expect(
      read([
        { type: 'tool-input-start', toolCallId: 'c1', toolName: 'getWeather' },
        { type: 'tool-input-delta', toolCallId: 'c1', inputTextDelta: '{"city"' },
        {
          type: 'tool-input-available',
          toolCallId: 'c1',
          toolName: 'getWeather',
          input: { city: 'SF' },
        },
        { type: 'tool-output-available', toolCallId: 'c1', output: { weather: 'sunny' } },
      ]),
    ).toEqual([
      { type: 'tool-call-start', toolCallId: 'c1', toolName: 'getWeather' },
      { type: 'tool-call-delta', toolCallId: 'c1', delta: '{"city"' },
      { type: 'tool-call', toolCallId: 'c1', toolName: 'getWeather', input: { city: 'SF' } },
      { type: 'tool-result', toolCallId: 'c1', output: { weather: 'sunny' } },
    ])
  })

  it('converts tool errors, denied tools and approval requests', () => {
    expect(
      read([
        { type: 'tool-output-error', toolCallId: 'c1', errorText: 'No network' },
        { type: 'tool-output-denied', toolCallId: 'c2' },
        { type: 'tool-approval-request', toolCallId: 'c3', approvalId: 'a1', reason: 'Review' },
      ]),
    ).toEqual([
      { type: 'tool-result', toolCallId: 'c1', error: 'No network' },
      { type: 'tool-result', toolCallId: 'c2', error: 'The user denied the tool call' },
      { type: 'tool-approval-request', toolCallId: 'c3', approvalId: 'a1', reason: 'Review' },
    ])
  })

  it('converts errors and aborts', () => {
    expect(
      read([
        { type: 'error', errorText: 'Overloaded' },
        { type: 'abort', reason: 'user cancelled' },
      ]),
    ).toEqual([
      { type: 'error', message: 'Overloaded' },
      { type: 'finish', aborted: true, reason: 'user cancelled' },
    ])
  })

  it('ignores the parts that only mark structure', () => {
    expect(
      read([
        { type: 'text-start', id: 't' },
        { type: 'reasoning-start', id: 'r' },
        { type: 'reasoning-end', id: 'r' },
        { type: 'start-step' },
        { type: 'finish-step' },
      ]),
    ).toEqual([])
  })

  it('reports each part and each value that it does not convert', () => {
    const parts = [
      { type: 'source-url', sourceId: 's', url: 'https://example.com' },
      { type: 'source-document', sourceId: 's', mediaType: 'file', title: 'T' },
      { type: 'file', url: 'https://example.com/a.png', mediaType: 'image/png' },
      { type: 'reasoning-file', url: 'data:image/png;base64,x', mediaType: 'image/png' },
      { type: 'custom', kind: 'openai.compaction' },
      { type: 'tool-approval-response', approvalId: 'a', approved: false },
      { type: 'steering-message', id: 's', parts: [] },
      { type: 'reset-step' },
      { type: 'message-metadata', messageMetadata: { a: 1 } },
    ]
    expect(read(parts)).toEqual(
      parts.map(part => ({ type: 'data', name: 'unconverted', data: part })),
    )
    expect(read([null, 3, {}])).toEqual(
      [null, 3, {}].map(value => ({ type: 'data', name: 'unconverted', data: value })),
    )
  })

  it('in mixed mode, reads spec patches from the lines of the text', () => {
    const events = read(
      [
        { type: 'text-delta', id: 't1', delta: 'Here it is.\n{"op":"add","pa' },
        { type: 'text-delta', id: 't1', delta: 'th":"/root","value":"a"}\nDone' },
        { type: 'text-end', id: 't1' },
      ],
      { mixed: true },
    )
    expect(events).toEqual([
      { type: 'text', messageId: 't1', delta: 'Here it is.\n' },
      { type: 'spec', surfaceId: 't1', op: add },
      { type: 'text', messageId: 't1', delta: 'Done' },
    ])
  })
})

describe('aiSdkEvents', () => {
  async function* from(...items: unknown[]) {
    yield* items
  }
  const collect = async (source: AsyncIterable<AgentEvent>) => {
    const out: AgentEvent[] = []
    for await (const event of source) out.push(event)
    return out
  }

  it('reads objects, JSON strings and SSE events, and stops at [DONE]', async () => {
    const events = await collect(
      aiSdkEvents(
        from(
          { type: 'text-delta', id: 't', delta: 'a' },
          '{"type":"text-delta","id":"t","delta":"b"}',
          { event: 'message', data: '{"type":"text-delta","id":"t","delta":"c"}' },
          { event: 'message', data: '[DONE]' },
          { type: 'text-delta', id: 't', delta: 'late' },
        ),
      ),
    )
    expect(events.map(e => (e.type === 'text' ? e.delta : ''))).toEqual(['a', 'b', 'c'])
  })

  it('reports a string that is not JSON as a stream-error, and continues', async () => {
    const events = await collect(aiSdkEvents(from('{nope', { type: 'finish' })))
    expect(events).toMatchObject([
      {
        type: 'data',
        name: 'stream-error',
        data: { message: expect.stringContaining('not JSON') },
      },
      { type: 'finish' },
    ])
  })

  it('closes the open text at the end of a mixed stream', async () => {
    const events = await collect(
      aiSdkEvents(
        from({ type: 'text-delta', id: 't', delta: '{"op":"add","path":"/root","value":"a"}' }),
        {
          mixed: true,
        },
      ),
    )
    expect(events).toEqual([{ type: 'spec', surfaceId: 't', op: add }])
  })
})
