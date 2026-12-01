import { describe, expect, it } from 'vitest'
import { replayChunks } from '../src/index'

const chunks = [
  { at: 100, text: 'a' },
  { at: 100, text: 'b' },
  { at: 250, text: 'c' },
]

async function collect(source: AsyncIterable<string>) {
  const out: string[] = []
  for await (const text of source) out.push(text)
  return out
}

describe('replayChunks', () => {
  it('gives each chunk after the time from the start of the recording', async () => {
    const waits: number[] = []
    const source = replayChunks(chunks, { sleep: async ms => void waits.push(ms) })
    expect(await collect(source(new AbortController().signal))).toEqual(['a', 'b', 'c'])
    expect(waits).toEqual([100, 150])
  })

  it('plays faster or slower', async () => {
    const waits: number[] = []
    const source = replayChunks(chunks, { speed: 2, sleep: async ms => void waits.push(ms) })
    await collect(source(new AbortController().signal))
    expect(waits).toEqual([50, 75])
  })

  it('plays with no wait at speed 0', async () => {
    const waits: number[] = []
    const source = replayChunks(chunks, { speed: 0, sleep: async ms => void waits.push(ms) })
    expect(await collect(source(new AbortController().signal))).toEqual(['a', 'b', 'c'])
    expect(waits).toEqual([])
  })

  it('stops when the signal aborts', async () => {
    const controller = new AbortController()
    const source = replayChunks(chunks, {
      sleep: async () => {
        controller.abort()
      },
    })
    expect(await collect(source(controller.signal))).toEqual([])
  })

  it('waits with real timers by default', async () => {
    const start = Date.now()
    const source = replayChunks([{ at: 30, text: 'x' }])
    expect(await collect(source(new AbortController().signal))).toEqual(['x'])
    expect(Date.now() - start).toBeGreaterThanOrEqual(25)
  })

  it('ends a real wait at once when the signal aborts', async () => {
    const controller = new AbortController()
    const source = replayChunks([{ at: 10_000, text: 'x' }])
    const start = Date.now()
    setTimeout(() => controller.abort(), 10)
    expect(await collect(source(controller.signal))).toEqual([])
    expect(Date.now() - start).toBeLessThan(1000)
  })
})
