# Testing

No test of Marquetry calls a model or the network. A test uses a scripted stream, a fake
transport, or a recording.

```bash
pnpm add --save-dev @ember-marquetry/test-support
```

## Harnesses

A harness finds an element of a render by its spec id, with the `data-test-mq-element`
attribute. Each harness takes `{ within }` to look in one element.

| Harness                   | Package                                    | What it reads                                 |
| ------------------------- | ------------------------------------------ | --------------------------------------------- |
| `RenderHarness`           | `@ember-marquetry/test-support`            | Elements by id, fallbacks, skeletons, confirm |
| `ConfirmHarness`          | `@ember-marquetry/test-support`            | The confirm dialog of an action               |
| `StackHarness` and others | `@ember-marquetry/joinery/test-support`    | The layout parts and the page templates       |
| `FieldsetHarness`         | `@ember-marquetry/formwright/test-support` | The legend of a fieldset                      |
| `ChatHarness` and others  | `@ember-marquetry/chat/test-support`       | The chat, its messages, tools and MCP Apps    |
| `InspectorHarness`        | `@ember-marquetry/inspector/test-support`  | The tabs of the inspector                     |

The other components render Joinery components, and each one gets the spec id as its `@name`.
The harnesses of `@ember-joinery/test-support` thus find them by the spec id:
`new ButtonHarness('save')`.

## A scripted stream

`scriptedStream()` is a stream that the test controls: `push(line | object)`, `pushRaw(text)`,
`end()` and `fail(error)`. Pass it to `Generation.run`.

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

Before `end()`, use `waitUntil()` or `rerender()`: `settled()` waits for the end of the
stream. `streamOf(lines, { chunkSize })` is a complete stream in small chunks.

## Try it

This component renders a stream. In the guide, **Play** plays a small recording. Its test (the
**Test** tab) gives it a scripted stream in `@source`, and sends one patch at a time: while the
stream is open, the child that did not arrive is a skeleton.

<Example @name="testing-scripted-stream" @title="A component and its scripted test" />

Each example of this guide has a test, and each test ends with an axe audit.

## Recordings

A recording is a JSON file with each chunk of a model stream and its time from the start.
`replayChunks(chunks, { speed })` from `@ember-marquetry/core` plays it again as a stream
source. `speed: 0` plays it with no wait.

```ts
import { replayChunks } from '@ember-marquetry/core'
import recording from '../recordings/signup.json'

generation.run(replayChunks(recording.chunks, { speed: 0 }))
await settled()
```

The [Node example](/tools/server-node.md#record-streams) records new streams from a model.

## A fake transport

For a chat, `scriptedTransport(replies)` of `@ember-marquetry/chat/test-support` plays one
reply for each send. After the last reply, a run waits for `push`, `end` and `fail`. The
[chat page](/interfaces/chat.md) has an example.
