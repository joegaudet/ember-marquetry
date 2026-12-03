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

const spec = new RenderHarness()
await spec.read('has', 'main').should.be.true()
await spec.read('fallbacks').should.eql([])
```

## Harnesses

Each harness is a Harnessed harness: it extends `ComponentHarness` of `@harnessed-ts/core`.
Import `@harnessed-ts/should/register` one time in `tests/test-helper.ts`, and add
`@testing-library/dom` to your dev dependencies. Then each method has a `should`, and
`read(key, ...args)` gives one to each getter: `await spec.read('fallbacks').should.eql([])`.

- `RenderHarness`: `find(id)`, `findAll(id)`, `has(id)`, `text(id)`, `texts(id)`,
  `isDisabled(id)`, `press(id)`, `fallbacks`, `fallback(id)`, `skeletons`, `skeleton(id)`, `isConfirmOpen`,
  `confirmDialog`, `confirm()`, `cancel()`.
- `ConfirmHarness`: `isOpen`, `element`, `title`, `description`, `confirmButton`,
  `cancelButton`, `confirm()`, `cancel()`, `pressEscape()`.

Each harness takes `{ within }` to look in one element, or the env of Harnessed (a Jig story
gives one). The default is the root of the test.
The harnesses use the `data-test-mq-*` attributes, which `attributes` lists.

## Streams

- `scriptedStream()`: `push(line | object)`, `pushRaw(text)`, `end()`, `fail(error)` and
  `aborted`. Pass it to `Generation.run`. Before `end()`, use `waitUntil()` or `rerender()`:
  `settled()` waits for the end of the stream.
- `streamOf(lines, { chunkSize })`: a complete stream in small chunks.
