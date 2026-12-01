import { describe, expect, it } from 'vitest'
import { defineCatalog } from '@ember-marquetry/core'
import { z } from 'zod'
import { ModelRefusedError, recordStream } from '../src/record.ts'
import type { UiClient, UiStreamEvent } from '../src/stream-spec.ts'

const catalog = defineCatalog({
  components: { Text: { description: 'A line of text.', props: z.object({ text: z.string() }) } },
})

const delta = (text: string): UiStreamEvent => ({
  type: 'content_block_delta',
  delta: { type: 'text_delta', text },
})

function client(events: UiStreamEvent[], stopReason = 'end_turn'): UiClient {
  return {
    beta: {
      messages: {
        stream: () => ({
          async *[Symbol.asyncIterator]() {
            yield* events
          },
          finalMessage: async () => ({ stop_reason: stopReason }),
        }),
      },
    },
  }
}

describe('recordStream', () => {
  it('records each chunk with its time from the start, and the facts of the run', async () => {
    const times = [1000, 1040, 1100]
    const recording = await recordStream({
      client: client([delta('{"op":'), { type: 'message_start' }, delta('"add"}\n')]),
      catalog,
      prompt: 'A greeting',
      now: () => times.shift()!,
      date: () => new Date('2026-12-01T12:00:00.000Z'),
    })
    expect(recording).toEqual({
      format: 'marquetry-recording',
      version: 1,
      source: 'model',
      model: 'claude-opus-5-5',
      prompt: 'A greeting',
      recordedAt: '2026-12-01T12:00:00.000Z',
      chunks: [
        { at: 40, text: '{"op":' },
        { at: 100, text: '"add"}\n' },
      ],
    })
  })

  it('raises an error when the model refuses', async () => {
    await expect(
      recordStream({ client: client([], 'refusal'), catalog, prompt: 'x' }),
    ).rejects.toBeInstanceOf(ModelRefusedError)
  })
})
