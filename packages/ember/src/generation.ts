import { tracked } from '@glimmer/tracking'
import {
  createSpecStream,
  emptySpec,
  startRunSpan,
  type Catalog,
  type Issue,
  type PatchOp,
  type RunOutcome,
  type Spec,
  type StreamError,
  type StreamEvent,
} from '@ember-marquetry/core'
import { invoke, Machine, State, transition } from '@switchyard-ts/core'
import { machine } from '@switchyard-ts/ember'

/** The states of a generation. */
export class GenerationState extends State {
  declare private readonly brand: never
  /** No run started, or `reset()` ran. */
  static Idle = GenerationState.of('idle')
  /** The stream is open. */
  static Streaming = GenerationState.of('streaming')
  /** The stream ended. */
  static Done = GenerationState.of('done')
  /** The source threw an error. */
  static Error = GenerationState.of('error')
  /** `abort()` stopped the stream. */
  static Aborted = GenerationState.of('aborted')
}

type Chunk = string | Uint8Array
type Chunks = AsyncIterable<Chunk> | ReadableStream<Chunk>

/** A patch of the stream, with its line number from 1. */
export interface GenerationPatch {
  line: number
  op: PatchOp
}

/** Where a generation reads from: the chunks, or a function that gets the abort signal. */
export type GenerationSource = Chunks | ((signal: AbortSignal) => Chunks | Promise<Chunks>)

export interface GenerationOptions {
  /**
   * The object that owns the generation: a component, a service or the app owner. Its
   * destruction aborts the run.
   */
  owner?: object
  /** With a catalog, `issues` lists what is not valid in the spec. */
  catalog?: Pick<Catalog, 'validate'>
  /** In mixed mode, a line that is not a patch is text for the user. */
  mixed?: boolean
  /** The spec that each run starts from. Default: an empty spec. */
  spec?: Spec
}

/** One reader for the two kinds of chunks. `cancel` stops a read that waits. */
function open(chunks: Chunks): {
  next: () => Promise<{ done?: boolean; value?: Chunk }>
  cancel: () => void
} {
  const ignore = () => {}
  if (chunks instanceof ReadableStream) {
    const reader = chunks.getReader()
    return { next: () => reader.read(), cancel: () => void reader.cancel().catch(ignore) }
  }
  const iterator = chunks[Symbol.asyncIterator]()
  return {
    next: () => iterator.next(),
    cancel: () => void iterator.return?.().catch(ignore),
  }
}

class GenerationMachine extends Machine<GenerationState> {
  @tracked spec: Spec
  @tracked text = ''
  @tracked errors: readonly StreamError[] = []
  @tracked patches: readonly GenerationPatch[] = []
  @tracked error: unknown = undefined

  readonly options: GenerationOptions
  source: GenerationSource | undefined

  constructor(options: GenerationOptions) {
    super()
    this.options = options
    this.spec = options.spec ?? emptySpec()
  }

  clear() {
    this.spec = this.options.spec ?? emptySpec()
    this.text = ''
    this.errors = []
    this.patches = []
    this.error = undefined
  }

  // A run in the Streaming state enters the state again. That aborts the signal of the first run.
  @transition({ to: GenerationState.Streaming, reenter: true })
  run(source: GenerationSource) {
    this.clear()
    this.source = source
  }

  @transition({ from: GenerationState.Streaming, to: GenerationState.Aborted })
  abort() {}

  @transition({ to: GenerationState.Idle })
  reset() {
    this.clear()
  }

  @invoke(GenerationState.Streaming, {
    onDone: GenerationState.Done,
    onError: GenerationState.Error,
  })
  async read(signal: AbortSignal) {
    const stream = createSpecStream({ spec: this.spec, mixed: this.options.mixed })
    // The OpenTelemetry span of the run: counts and the outcome, and no content. The loop only
    // adds to a count. With no SDK in the page, the span does nothing.
    const run = startRunSpan('generation')
    let outcome: RunOutcome = 'done'
    let failure: unknown
    const apply = (events: StreamEvent[]) => {
      let text = ''
      const patches: GenerationPatch[] = []
      for (const event of events) {
        if (event.type === 'text') text += event.text
        else if (event.type === 'patch') patches.push({ line: event.line, op: event.op })
      }
      if (text !== '') this.text += text
      if (patches.length > 0) {
        this.patches = [...this.patches, ...patches]
        run.count('patch', patches.length)
      }
      if (stream.spec !== this.spec) this.spec = stream.spec
      if (stream.errors.length !== this.errors.length) this.errors = [...stream.errors]
    }
    try {
      const source = this.source!
      // A request that the source starts gets the trace context of the run span.
      const reader = open(
        await run.active(() => (typeof source === 'function' ? source(signal) : source)),
      )
      // A read that waits does not see the abort, so the abort ends the loop from the outside.
      const stop = new Promise<{ done: true; value?: undefined }>(resolve => {
        const onAbort = () => {
          reader.cancel()
          resolve({ done: true })
        }
        if (signal.aborted) onAbort()
        else signal.addEventListener('abort', onAbort, { once: true })
      })
      const decoder = new TextDecoder()
      for (;;) {
        const { done, value } = await Promise.race([run.active(() => reader.next()), stop])
        if (signal.aborted) {
          outcome = 'aborted'
          return
        }
        if (done) break
        if (value === undefined) continue
        apply(
          stream.push(typeof value === 'string' ? value : decoder.decode(value, { stream: true })),
        )
      }
      apply(stream.end())
    } catch (error) {
      // An error after an abort is the result of the abort. It is not a failure of the run.
      if (signal.aborted) {
        outcome = 'aborted'
        return
      }
      outcome = 'error'
      failure = error
      this.error = error
      throw error
    } finally {
      run.count('stream_error', stream.errors.length)
      run.end(outcome, failure)
    }
  }
}

/**
 * Runs one generation: it reads a stream of JSONL patches and builds the spec. Its state is a
 * Switchyard machine, and each property is tracked.
 *
 *   generation = new Generation({ owner: this, catalog })
 *   this.generation.run(signal => fetchLines('/api/generate', { signal }))
 *
 *   <Render @spec={{this.generation.spec}} @streaming={{this.generation.isStreaming}} … />
 */
export class Generation {
  readonly #machine: GenerationMachine

  constructor(options: GenerationOptions = {}) {
    const instance = new GenerationMachine(options)
    this.#machine = options.owner ? machine(options.owner, instance) : instance.start()
  }

  /** The state of the machine. */
  get status(): GenerationState {
    return this.#machine.state
  }

  /** True while the stream is open. */
  get isStreaming(): boolean {
    return this.status === GenerationState.Streaming
  }

  /** The spec after the patches so far. Each patch makes a new object. */
  get spec(): Spec {
    return this.#machine.spec
  }

  /** Mixed mode: the text that the model wrote for the user. */
  get text(): string {
    return this.#machine.text
  }

  /** The lines of the stream that are not valid patches. */
  get errors(): readonly StreamError[] {
    return this.#machine.errors
  }

  /** Each patch of the run so far, with its line number, in order. */
  get patches(): readonly GenerationPatch[] {
    return this.#machine.patches
  }

  /** The error that the source threw, in the `Error` state. */
  get error(): unknown {
    return this.#machine.error
  }

  /** What the catalog finds not valid in the spec. Empty when there is no catalog. */
  get issues(): Issue[] {
    return this.#machine.options.catalog?.validate(this.spec, { partial: this.isStreaming }) ?? []
  }

  /** Starts a run. A run that is active aborts first. */
  run(source: GenerationSource): void {
    this.#machine.run(source)
  }

  /** Aborts the signal and stops the read. The spec so far stays. No effect when no run is active. */
  abort(): void {
    if (this.isStreaming) this.#machine.abort()
  }

  /** Aborts a run, and goes back to the `Idle` state and the first spec. */
  reset(): void {
    this.#machine.reset()
  }
}
