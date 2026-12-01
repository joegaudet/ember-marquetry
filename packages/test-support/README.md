# @ember-marquetry/test-support

Test harnesses for Marquetry, and a stream that a test controls. No test needs a model or the
network.

```ts
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'

const stream = scriptedStream()
generation.run(stream)
stream.push({ op: 'add', path: '/root', value: 'main' })
stream.end()
await settled()

const harness = new RenderHarness()
assert.dom(harness.find('main')).exists()
assert.deepEqual(harness.fallbacks, [])
```

## Harnesses

- `RenderHarness`: `find(id)`, `findAll(id)`, `has(id)`, `fallbacks`, `fallback(id)`,
  `skeletons`, `skeleton(id)`, `isConfirmOpen`, `confirmDialog`, `confirm()`, `cancel()`.
- `ConfirmHarness`: `isOpen`, `element`, `title`, `description`, `confirmButton`,
  `cancelButton`, `confirm()`, `cancel()`, `pressEscape()`.

Each harness takes `{ within }` to look in one element. The default is the root of the test.
The harnesses use the `data-test-mq-*` attributes, which `attributes` lists.

## Streams

- `scriptedStream()`: `push(line | object)`, `pushRaw(text)`, `end()`, `fail(error)` and
  `aborted`. Pass it to `Generation.run`. Before `end()`, use `waitUntil()` or `rerender()`:
  `settled()` waits for the end of the stream.
- `streamOf(lines, { chunkSize })`: a complete stream in small chunks.
