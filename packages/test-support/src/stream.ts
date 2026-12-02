type Item = { chunk: string } | { error: unknown } | { done: true }

/** A stream that a test controls. It is a source for `Generation.run`. */
export interface ScriptedStream {
  (signal?: AbortSignal): AsyncIterable<string>
  /** Sends one line. An object becomes one JSON line. */
  push(line: string | object): void
  /** Sends text as it is, with no newline, so a test can cut a line in two chunks. */
  pushRaw(text: string): void
  /** Closes the stream. */
  end(): void
  /** Makes the stream throw `error` after the chunks that wait. */
  fail(error: unknown): void
  /** True after the signal of a reader aborted. */
  readonly aborted: boolean
}

/**
 * Makes a stream that a test controls. No model and no network are necessary.
 *
 *   const stream = scriptedStream()
 *   generation.run(stream)
 *   stream.push({ op: 'add', path: '/root', value: 'main' })
 *   stream.end()
 *   await settled()
 *
 * `settled()` waits for the end of the stream. Before the end, use `waitUntil()` or `rerender()`.
 */
export function scriptedStream(): ScriptedStream {
  const queue: Item[] = []
  let wake: (() => void) | undefined
  let aborted = false

  const add = (item: Item) => {
    queue.push(item)
    wake?.()
  }

  async function* read(signal?: AbortSignal): AsyncGenerator<string> {
    while (!signal?.aborted) {
      const item = queue.shift()
      if (!item) {
        await new Promise<void>(resolve => (wake = resolve))
        wake = undefined
      } else if ('chunk' in item) yield item.chunk
      else if ('error' in item) throw item.error
      else return
    }
  }

  // The listener starts with the call, not with the first read: an abort can come before it.
  function start(signal?: AbortSignal): AsyncGenerator<string> {
    const onAbort = () => {
      aborted = true
      wake?.()
    }
    if (signal?.aborted) onAbort()
    else signal?.addEventListener('abort', onAbort, { once: true })
    return read(signal)
  }

  return Object.defineProperty(
    Object.assign(start, {
      push: (line: string | object) =>
        add({ chunk: (typeof line === 'string' ? line : JSON.stringify(line)) + '\n' }),
      pushRaw: (text: string) => add({ chunk: text }),
      end: () => add({ done: true }),
      fail: (error: unknown) => add({ error }),
      // The getter below replaces this value.
      aborted: false,
    }),
    'aborted',
    { get: () => aborted },
  )
}

/**
 * A complete stream of `lines`, sent in small chunks. An object becomes one JSON line.
 * `chunkSize` is the number of characters in each chunk. Default: 16.
 */
export async function* streamOf(
  lines: readonly (string | object)[],
  { chunkSize = 16 }: { chunkSize?: number } = {},
): AsyncGenerator<string> {
  const text = lines
    .map(line => (typeof line === 'string' ? line : JSON.stringify(line)))
    .join('\n')
  for (let at = 0; at < text.length; at += chunkSize) {
    // Each chunk comes in its own microtask, as chunks from a network do.
    yield await Promise.resolve(text.slice(at, at + chunkSize))
  }
}
