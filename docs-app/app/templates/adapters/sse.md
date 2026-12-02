# SSE

`@ember-marquetry/sse` is a small fetch client. It reads a JSONL or a Server-Sent Events
endpoint, and gives the text to the spec compiler. It has no dependency on an AI SDK.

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
call. A JSONL body goes out unchanged. A `text/event-stream` body gives one line for each event,
and stops at `[DONE]`. A response that is not ok throws an `HttpError` with `status` and
`body`.

## Try it

This example gives `streamFrom` a fake `fetch` that answers with the patches of
`recordings/signup.json` as Server-Sent Events. Nothing goes to a network.

<Example @name="sse-stream" @title="streamFrom with Server-Sent Events" />

## The exports

| Export                         | What it does                                                       |
| ------------------------------ | ------------------------------------------------------------------ |
| `streamFrom(url, options)`     | A stream source. Options: the `fetch` options, `fetch`, `format`.  |
| `parseSse(chunks)`             | Parses Server-Sent Events from text chunks.                        |
| `readText(stream)`             | Decodes a byte stream to text chunks.                              |
| `HttpError`                    | The error for a response that is not ok.                           |
| `jsonlTransport(url, options)` | A chat transport for a JSONL spec endpoint.                        |
| `guardRun(events, signal)`     | Makes a run end with `finish` or `error`, also after an exception. |

## A chat transport

`jsonlTransport` posts `{ prompt, spec }`, as the [example servers](/tools/server-node.md) read
it. `prompt` is the last message of the user. `spec` is the current spec of the surface.

- The patches change the surface `main`. Give `surfaceId` to change a different one.
- A line that is not a patch becomes a `stream-error` data part, and the run continues.
- With `mixed: true`, a line that is not a patch is text for the user.
- A failed request gives an `error` event. An abort gives `finish` with `aborted: true`.

This example gives `jsonlTransport` a fake `fetch` that answers with the JSONL of
`recordings/signup.json`. Send a message: the patches make the surface, and the example shows
the body that the transport posted.

<Example @name="sse-jsonl-transport" @title="jsonlTransport in a chat" />
