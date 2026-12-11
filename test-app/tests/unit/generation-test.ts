import { module, test } from 'qunit'
import { setupTest } from 'test-app/tests/helpers'
import { settled, waitUntil } from '@ember/test-helpers'
import { destroy } from '@ember/destroyable'
import { injectTraceContext, TRACER_NAME } from '@ember-marquetry/core'
import { Generation, GenerationState } from '@ember-marquetry/ember'
import { scriptedStream, streamOf } from '@ember-marquetry/test-support'
import { catalog } from '../fixtures/catalog'
import { recordSpans, spanText } from '../helpers/otel'

const ROOT = { op: 'add', path: '/root', value: 'main' }
const MAIN = { op: 'add', path: '/elements/main', value: { type: 'Text', props: { text: 'Hi' } } }

/** Lets the reader of a stream take what the test pushed. `settled()` waits for the whole stream. */
const turn = () => new Promise(resolve => setTimeout(resolve))

module('Unit | Generation', function (hooks) {
  setupTest(hooks)

  test('it goes from Idle to Streaming to Done, and builds the spec', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const stream = scriptedStream()
    assert.strictEqual(generation.status, GenerationState.Idle)
    assert.false(generation.isStreaming)
    assert.deepEqual(generation.spec, { root: null, elements: {}, state: {} })

    generation.run(stream)
    assert.strictEqual(generation.status, GenerationState.Streaming)
    assert.true(generation.isStreaming)

    stream.push(ROOT)
    await waitUntil(() => generation.spec.root === 'main')
    assert.true(generation.isStreaming)

    stream.push(JSON.stringify(MAIN))
    stream.end()
    await settled()

    assert.strictEqual(generation.status, GenerationState.Done)
    assert.false(generation.isStreaming)
    assert.strictEqual(generation.spec.elements['main']?.type, 'Text')
    assert.deepEqual(generation.errors, [])
    assert.false(stream.aborted)
  })

  test('it applies a line that comes in more than one chunk', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const stream = scriptedStream()
    generation.run(stream)
    const line = JSON.stringify(ROOT)

    stream.pushRaw(line.slice(0, 10))
    await turn()
    assert.strictEqual(generation.spec.root, null)

    stream.pushRaw(line.slice(10) + '\n')
    await waitUntil(() => generation.spec.root === 'main')

    stream.pushRaw(JSON.stringify(MAIN))
    stream.end()
    await settled()

    assert.strictEqual(
      generation.spec.elements['main']?.type,
      'Text',
      'the last line has no newline',
    )
  })

  test('mixed mode: lines that are not patches are text', async function (assert) {
    const generation = new Generation({ owner: this.owner, mixed: true })
    generation.run(streamOf(['Here is your page.', ROOT, 'Done.'], { chunkSize: 5 }))
    await settled()

    assert.strictEqual(generation.text, 'Here is your page.\nDone.')
    assert.strictEqual(generation.spec.root, 'main')
    assert.strictEqual(generation.status, GenerationState.Done)
  })

  test('a bad line is an error, and the stream continues', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    generation.run(streamOf(['not json', ROOT, { op: 'remove', path: '/elements/none' }]))
    await settled()

    assert.strictEqual(generation.status, GenerationState.Done)
    assert.strictEqual(generation.spec.root, 'main')
    assert.deepEqual(
      generation.errors.map(error => error.line),
      [1, 3],
    )
  })

  test('it keeps each patch with its line number, and a new run clears them', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    generation.run(streamOf([ROOT, 'not json', MAIN]))
    await settled()

    const lines = () => generation.patches.map(patch => `${patch.line} ${JSON.stringify(patch.op)}`)
    assert.deepEqual(lines(), [`1 ${JSON.stringify(ROOT)}`, `3 ${JSON.stringify(MAIN)}`])
    generation.run(streamOf([ROOT]))
    await settled()
    assert.deepEqual(lines(), [`1 ${JSON.stringify(ROOT)}`])
    generation.reset()
    assert.deepEqual(generation.patches, [])
  })

  test('with a catalog, it lists the issues of the spec', async function (assert) {
    const generation = new Generation({ owner: this.owner, catalog })
    const stream = scriptedStream()
    generation.run(stream)
    stream.push({
      op: 'add',
      path: '/elements/main',
      value: { type: 'Stack', children: ['later'] },
    })
    stream.push(ROOT)
    await waitUntil(() => generation.spec.root === 'main')
    assert.deepEqual(generation.issues, [], 'a child that did not arrive is not an issue yet')

    stream.end()
    await settled()

    assert.deepEqual(
      generation.issues.map(issue => issue.code),
      ['missing-child'],
    )
  })

  test('abort stops the read and aborts the signal', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const stream = scriptedStream()
    generation.run(stream)
    stream.push(ROOT)
    await waitUntil(() => generation.spec.root === 'main')

    generation.abort()

    assert.strictEqual(generation.status, GenerationState.Aborted)
    assert.true(stream.aborted)
    stream.push(MAIN)
    await settled()
    assert.deepEqual(generation.spec.elements, {}, 'a chunk after the abort does not apply')
    assert.strictEqual(generation.spec.root, 'main', 'the spec so far stays')

    generation.abort()
    assert.strictEqual(generation.status, GenerationState.Aborted, 'a second abort has no effect')
  })

  test('a second run aborts the first', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const first = scriptedStream()
    const second = scriptedStream()
    generation.run(first)
    first.push(ROOT)
    await waitUntil(() => generation.spec.root === 'main')

    generation.run(second)

    assert.true(first.aborted)
    assert.false(second.aborted)
    assert.strictEqual(generation.status, GenerationState.Streaming)
    assert.strictEqual(generation.spec.root, null, 'the new run starts from the first spec')

    first.push(MAIN)
    second.push({ op: 'add', path: '/root', value: 'other' })
    second.end()
    await settled()

    assert.strictEqual(generation.status, GenerationState.Done)
    assert.strictEqual(generation.spec.root, 'other')
    assert.deepEqual(generation.spec.elements, {})
  })

  test('a source that throws gives Error', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const failure = new Error('503')
    generation.run(() => Promise.reject(failure))
    await settled()

    assert.strictEqual(generation.status, GenerationState.Error)
    assert.strictEqual(generation.error, failure)

    const stream = scriptedStream()
    generation.run(stream)
    assert.strictEqual(generation.error, undefined, 'a new run clears the error')
    stream.push(ROOT)
    stream.fail(failure)
    await settled()

    assert.strictEqual(generation.status, GenerationState.Error)
    assert.strictEqual(generation.error, failure)
    assert.strictEqual(generation.spec.root, 'main', 'the spec so far stays')
  })

  test('it reads a ReadableStream of bytes', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const bytes = new TextEncoder().encode(
      `${JSON.stringify(ROOT)}\n{"op":"add","path":"/state/a","value":"é"}\n`,
    )
    let cancelled = false
    const source = new ReadableStream<Uint8Array>({
      start(controller) {
        // The cut is inside the two bytes of "é".
        controller.enqueue(bytes.slice(0, bytes.length - 4))
        controller.enqueue(bytes.slice(bytes.length - 4))
        controller.close()
      },
      cancel() {
        cancelled = true
      },
    })
    generation.run(source)
    await settled()

    assert.strictEqual(generation.status, GenerationState.Done)
    assert.deepEqual(generation.spec.state, { a: 'é' })
    assert.false(cancelled)
  })

  test('abort cancels a ReadableStream', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    let cancelled = false
    generation.run(
      new ReadableStream<string>({
        cancel() {
          cancelled = true
        },
      }),
    )
    await turn()
    generation.abort()
    await settled()

    assert.true(cancelled)
    assert.strictEqual(generation.status, GenerationState.Aborted)
  })

  test('reset goes back to Idle and to the first spec', async function (assert) {
    const start = { root: 'a', elements: { a: { type: 'Text', props: { text: 'A' } } }, state: {} }
    const generation = new Generation({ owner: this.owner, spec: start, mixed: true })
    assert.strictEqual(generation.spec, start)
    generation.run(streamOf(['Text', { op: 'add', path: '/state/x', value: 1 }]))
    await settled()
    assert.deepEqual(generation.spec.state, { x: 1 })

    generation.reset()

    assert.strictEqual(generation.status, GenerationState.Idle)
    assert.strictEqual(generation.spec, start)
    assert.strictEqual(generation.text, '')

    const stream = scriptedStream()
    generation.run(stream)
    generation.reset()
    assert.true(stream.aborted, 'reset aborts a run')
    assert.strictEqual(generation.status, GenerationState.Idle)
    await settled()
  })

  test('the destruction of the owner aborts the run', async function (assert) {
    const owner = {}
    const generation = new Generation({ owner })
    const stream = scriptedStream()
    generation.run(stream)
    await turn()

    destroy(owner)
    await settled()

    assert.true(stream.aborted)
  })
})

module('Unit | Generation | OpenTelemetry', function (hooks) {
  setupTest(hooks)
  const recorder = recordSpans(hooks)

  test('a run that ends makes one run span with counts, and no content', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const stream = scriptedStream()
    generation.run(stream)
    stream.push(ROOT)
    stream.push({ ...MAIN, value: { type: 'Text', props: { text: 'SECRET-spec' } } })
    stream.pushRaw('SECRET-bad-line\n')
    await waitUntil(() => generation.errors.length === 1)
    assert.deepEqual(recorder.spans(), [], 'the span is open while the stream is open')
    stream.end()
    await settled()

    assert.strictEqual(generation.status, GenerationState.Done)
    const run = recorder.named('marquetry.run')
    assert.strictEqual(run.instrumentationScope.name, TRACER_NAME)
    assert.deepEqual(run.attributes, {
      'marquetry.run.kind': 'generation',
      'marquetry.run.outcome': 'done',
      'marquetry.run.patch_count': 2,
      'marquetry.run.stream_error_count': 1,
    })
    assert.false(spanText(recorder.spans()).includes('SECRET'))
  })

  test('a source that throws ends the run span with the type of the error only', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    generation.run(() => Promise.reject(new TypeError('SECRET-message')))
    await settled()

    assert.strictEqual(generation.status, GenerationState.Error)
    const run = recorder.named('marquetry.run')
    assert.strictEqual(run.attributes['marquetry.run.outcome'], 'error')
    assert.strictEqual(run.attributes['error.type'], 'TypeError')
    assert.false(spanText(recorder.spans()).includes('SECRET'))
  })

  test('an abort ends the run span as aborted, and a second run makes a second span', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const first = scriptedStream()
    generation.run(first)
    first.push(ROOT)
    await waitUntil(() => generation.spec.root === 'main')
    generation.abort()
    await settled()
    assert.deepEqual(
      recorder.spans().map(span => span.attributes['marquetry.run.outcome']),
      ['aborted'],
    )
    assert.strictEqual(recorder.spans()[0]?.attributes['error.type'], undefined)

    const second = scriptedStream()
    generation.run(second)
    second.end()
    await settled()
    assert.deepEqual(
      recorder.spans().map(span => span.attributes['marquetry.run.outcome']),
      ['aborted', 'done'],
    )
  })

  test('a request that the source starts gets the trace context of the run span', async function (assert) {
    const generation = new Generation({ owner: this.owner })
    const seen: (HeadersInit | undefined)[] = []
    // A source as `streamFrom` makes it: the request starts in the first step of the stream.
    generation.run(async function* () {
      seen.push(injectTraceContext(undefined))
      yield JSON.stringify(ROOT) + '\n'
    })
    await settled()

    const { traceId, spanId } = recorder.named('marquetry.run').spanContext()
    assert.strictEqual(new Headers(seen[0]).get('traceparent'), `00-${traceId}-${spanId}-01`)
  })
})
