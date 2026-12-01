# @ember-marquetry/sse

A small fetch client for [Marquetry](https://joegaudet.com/ember-marquetry/). It reads a JSONL
or a Server-Sent Events endpoint, and gives the text to the spec compiler. It has no
dependency on an AI SDK.

```bash
pnpm add @ember-marquetry/sse
```

```ts
import { streamFrom } from '@ember-marquetry/sse'

const source = streamFrom('/api/ui', {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ prompt }),
})

generation.run(source) // `Generation` from @ember-marquetry/ember
```

`streamFrom` returns a function that takes an `AbortSignal` and makes one request for each
call. A JSONL body goes out unchanged. A `text/event-stream` body gives one line for each
event, and stops at `[DONE]`. A response that is not ok throws an `HttpError` with `status`
and `body`.

| Export                         |                                                                    |
| ------------------------------ | ------------------------------------------------------------------ |
| `streamFrom(url, options)`     | A stream source. Options: the `fetch` options, `fetch`, `format`.  |
| `parseSse(chunks)`             | Parses Server-Sent Events from text chunks.                        |
| `readText(stream)`             | Decodes a byte stream to text chunks.                              |
| `HttpError`                    | The error for a response that is not ok.                           |
| `jsonlTransport(url, options)` | A chat transport for a JSONL spec endpoint.                        |
| `guardRun(events, signal)`     | Makes a run end with `finish` or `error`, also after an exception. |

## A chat transport

A transport sends a thread and gives the agent events of the reply. Each adapter package has
one, and each one has the same shape: `send(thread, signal)`.

```ts
import { reduceThread, addUserMessage, emptyThread } from '@ember-marquetry/core'
import { jsonlTransport } from '@ember-marquetry/sse'

const transport = jsonlTransport('/api/ui')
let thread = addUserMessage(emptyThread(), prompt)
for await (const event of transport.send(thread, controller.signal)) {
  thread = reduceThread(thread, event)
}
```

- `jsonlTransport` posts `{ prompt, spec }`, as the example servers read it. `prompt` is the
  last message of the user. `spec` is the current spec of the surface, when there is one.
  Give `body(thread)` to send a different body.
- The patches change the surface `main`. Give `surfaceId` to change a different one.
- A line that is not a patch becomes a `stream-error` data part, and the run continues.
- With `mixed: true`, a line that is not a patch is text for the user.
- A failed request gives an `error` event. An abort gives `finish` with `aborted: true`.
