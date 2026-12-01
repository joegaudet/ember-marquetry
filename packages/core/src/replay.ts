export interface ReplayOptions {
  /** 1 plays at the recorded speed, 2 plays two times faster, 0 plays with no wait. */
  speed?: number
  /** For tests. Default: a timer that the signal ends. */
  sleep?: (ms: number, signal: AbortSignal) => Promise<void>
}

function wait(ms: number, signal: AbortSignal): Promise<void> {
  return new Promise(resolve => {
    const timer = setTimeout(done, ms)
    function done() {
      clearTimeout(timer)
      signal.removeEventListener('abort', done)
      resolve()
    }
    signal.addEventListener('abort', done, { once: true })
  })
}

/**
 * Plays recorded chunks again at their recorded times. Each chunk has `at`, the milliseconds
 * from the start of the request. The result is a stream source for `Generation.run`.
 */
export function replayChunks(
  chunks: readonly { at: number; text: string }[],
  options: ReplayOptions = {},
): (signal: AbortSignal) => AsyncGenerator<string> {
  const speed = options.speed ?? 1
  const sleep = options.sleep ?? wait
  return async function* (signal) {
    let last = 0
    for (const chunk of chunks) {
      if (signal.aborted) return
      const delay = speed > 0 ? Math.max(0, chunk.at - last) / speed : 0
      last = Math.max(last, chunk.at)
      if (delay > 0) await sleep(delay, signal)
      if (signal.aborted) return
      yield chunk.text
    }
  }
}
