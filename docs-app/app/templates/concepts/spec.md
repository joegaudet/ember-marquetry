# The spec

A spec is the user interface as data. It has a flat map of elements, the id of the root, and the
state. The model writes it as a stream of patches.

## The shape

```ts
import type { Spec } from '@ember-marquetry/core'

const spec: Spec = {
  root: 'main',
  elements: {
    main: { type: 'Stack', props: { gap: 4 }, children: ['title'] },
    title: { type: 'Heading', props: { text: { $state: '/user/name' } } },
  },
  state: { user: { name: 'Ada' } },
}
```

An element has a `type` from the catalog and its `props`. It can have `children` (a list of element
ids) and `slots` (a slot name to a list of ids). It can also have `on` (an event name to actions),
`visible` (a condition) and `repeat` (`{ each: "/path" }`). The elements are flat, so a patch can
add one element and not change the others.

## Patches: JSON Lines of RFC 6902

A model does not write the spec as one object. It writes JSON Lines, and each line is one
[RFC 6902](https://www.rfc-editor.org/rfc/rfc6902) patch operation. The interface then shows
while the model writes.

```json
{"op":"add","path":"/root","value":"layout"}
{"op":"add","path":"/elements/layout","value":{"type":"GridAreas","props":{},"children":["a-header"]}}
{"op":"add","path":"/state/done","value":64}
```

Push **Play the recording**. The counter shows each patch. The JSON below the render shows the spec
after each patch. The recording is `recordings/grid-areas.json`.

<Example @name="spec-stream" @title="A spec, patch by patch" />

## The stream compiler

`createSpecStream` from `@ember-marquetry/core` reads the chunks of a response. A chunk can
divide a line.

```ts
import { createSpecStream } from '@ember-marquetry/core'

const stream = createSpecStream()
for await (const chunk of response) stream.push(chunk)
stream.end()
stream.spec // the spec so far; each patch makes a new object
stream.errors // lines that were not valid; a bad line never stops the stream
```

In an Ember app, `Generation` from `@ember-marquetry/ember` does this for you. Give its `spec`
and its `isStreaming` to `<Render>`:

- `run(source)` reads an `AsyncIterable` or a `ReadableStream` of strings or bytes, or a
  function `(signal) => source`. A second `run` aborts the first.
- `abort()` stops the read. `reset()` goes back to `Idle`.
- `status`, `isStreaming`, `spec`, `text`, `errors`, `patches`, `error` and `issues` are tracked
  properties.
- The destruction of the owner aborts the run.

## Prose and patches in one reply

With `createSpecStream({ mixed: true })`, or `new Generation({ owner, catalog, mixed: true })`,
a line that is not a patch is text for the user. A model can then write prose and a spec in one
reply. `generation.text` has the prose.

<Example @name="spec-mixed" @title="Mixed mode" />

## Rules of the renderer

- A patch that makes the document not a spec does not apply.
- An element that did not arrive yet shows a skeleton while the stream is open. When the stream
  is closed, it shows the fallback.
- A cycle shows the fallback. A spec with no root renders nothing.
- The renderer never renders HTML from the spec, and it compiles no template at runtime.

<div class="callout callout--warning">

**No error boundary.** Ember has no error boundary. When a registered component throws while it
renders, `<Render>` cannot catch the error. The checks of the catalog run before a component
renders. So a spec that is not valid does not cause this error. An error in the code of a component
does.

</div>
