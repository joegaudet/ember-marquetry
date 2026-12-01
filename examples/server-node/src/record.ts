import { streamSpec, type StreamSpecOptions } from './stream-spec.ts'

export { ModelEmptyError, ModelRefusedError } from './stream-spec.ts'

/**
 * A recorded stream: each chunk of text and its time in milliseconds from the start of the
 * request. The demo plays it again at the same speed. `source` is `model` for a real
 * recording, and `scripted` for a file that a person wrote.
 */
export interface Recording {
  format: 'marquetry-recording'
  version: 1
  source: 'model' | 'scripted'
  model?: string
  prompt: string
  recordedAt?: string
  chunks: { at: number; text: string }[]
}

export interface RecordOptions extends StreamSpecOptions {
  /** The clock in milliseconds. For tests. */
  now?: () => number
  /** The date of the recording. For tests. */
  date?: () => Date
}

/** Records one stream of spec patches from Claude. */
export async function recordStream(options: RecordOptions): Promise<Recording> {
  const now = options.now ?? (() => performance.now())
  const start = now()
  const chunks: Recording['chunks'] = []
  for await (const text of streamSpec(options)) {
    chunks.push({ at: Math.round(now() - start), text })
  }
  return {
    format: 'marquetry-recording',
    version: 1,
    source: 'model',
    model: options.model ?? 'claude-opus-5-5',
    prompt: options.prompt,
    recordedAt: (options.date?.() ?? new Date()).toISOString(),
    chunks,
  }
}
