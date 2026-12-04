# AI SDK

`@ember-marquetry/ai-sdk` reads a [Vercel AI SDK](https://ai-sdk.dev) UI message stream. It gives
Marquetry agent events: text, spec patches and tool calls. The browser does not need the `ai`
package.

```bash
pnpm add @ember-marquetry/ai-sdk @ember-marquetry/sse
```

```ts
import { aiSdkEvents } from '@ember-marquetry/ai-sdk'
import { parseSse, readText } from '@ember-marquetry/sse'

const response = await fetch('/api/chat', { method: 'POST', body })

for await (const event of aiSdkEvents(parseSse(readText(response.body!)))) {
  // event.type: 'text' | 'spec' | 'tool-call' | 'tool-result' | 'data' | ...
}
```

## How a spec arrives

- **A data part.** On the server, write `{ type: 'data-spec', id: 'main', data: op }` with the
  `writer` of `createUIMessageStream`. `data` is one RFC 6902 operation or a list. The `id` is
  the surface. Set `specPart` to use another part name.
- **Lines in the text.** With `aiSdkEvents(parts, { mixed: true })`, the reader takes the patch
  lines from the text of the model. It gives the other lines as text.

## Try it

`aiSdkTransport` posts the body of `toAiSdkRequest` and reads the stream. This example gives it
a fake `fetch` with a recorded stream: text parts, then two `data-spec` parts.

<Example @name="ai-sdk-transport" @title="aiSdkTransport with a recorded stream" />

## The parts

| AI SDK part                                                        | Agent event                                       |
| ------------------------------------------------------------------ | ------------------------------------------------- |
| `start`, `finish`, `abort`, `error`                                | `run-start`, `finish`, `error`                    |
| `text-delta`, `reasoning-delta`                                    | `text`, `reasoning`                               |
| `tool-input-start`, `tool-input-delta`, `tool-input-available`     | `tool-call-start`, `tool-call-delta`, `tool-call` |
| `tool-output-available`, `tool-output-error`, `tool-output-denied` | `tool-result`                                     |
| `tool-approval-request`                                            | `tool-approval-request`                           |
| `data-spec`                                                        | `spec`                                            |
| Other `data-*` parts                                               | `data`                                            |

The reader ignores only the parts that mark structure: `text-start`, `reasoning-start`,
`reasoning-end`, `start-step` and `finish-step`. It does not drop a value:

- Each other part (for example `source-url`, `source-document`, `file`, `custom`,
  `tool-approval-response` and `reset-step`) becomes a `data` event named `unconverted`. Its
  `data` is the part.
- A problem in one part becomes a `data` event named `stream-error`, and the run continues. Problems
  of this kind are an item that is not JSON and a `data-spec` part with no patch. A line of a mixed
  text that is not a patch is also a problem. `error` is only for a failed run.

## The next request

`toAiSdkRequest(thread, { chatId })` makes the body that `useChat` sends. A tool call is a
`tool-<name>` part. An approval is the `approval` of the tool part: `answerToolApproval(thread,
id, approved)` from `@ember-marquetry/core` sets it. A surface is a `data-spec` part with the
whole spec, so the model can see what it built.
