# @ember-marquetry/ag-ui

Reads an [AG-UI](https://docs.ag-ui.com) event stream and gives
[Marquetry](https://joegaudet.com/ember-marquetry/) agent events: text, spec patches, tool
calls and shared state.

```bash
pnpm add @ember-marquetry/ag-ui @ember-marquetry/sse
```

```ts
import { agUiEvents } from '@ember-marquetry/ag-ui'
import { parseSse, readText } from '@ember-marquetry/sse'

const response = await fetch('/agent', {
  method: 'POST',
  headers: { 'content-type': 'application/json', accept: 'text/event-stream' },
  body: JSON.stringify({ threadId, runId, messages }),
})

for await (const event of agUiEvents(parseSse(readText(response.body!)))) {
  // event.type: 'text' | 'spec' | 'tool-call' | 'tool-result' | 'state' | ...
}
```

## How a spec arrives

An agent sends a spec in one of two ways:

- An activity with the `activityType` `marquetry`. The `ACTIVITY_SNAPSHOT` content is the
  spec, and each `ACTIVITY_DELTA` patch is a list of RFC 6902 operations on it. The
  `messageId` is the surface.
- A `CUSTOM` event with the name `marquetry.patch`. The value is one operation, a list, or
  `{ surfaceId, ops }`.

## The events

| AG-UI                                                                   | Agent event                                       |
| ----------------------------------------------------------------------- | ------------------------------------------------- |
| `RUN_STARTED`, `RUN_FINISHED`, `RUN_ERROR`                              | `run-start`, `finish`, `error`                    |
| `TEXT_MESSAGE_CONTENT`, `TEXT_MESSAGE_CHUNK`                            | `text`                                            |
| `REASONING_MESSAGE_CONTENT`, `REASONING_MESSAGE_CHUNK`                  | `reasoning`                                       |
| `TOOL_CALL_START`, `TOOL_CALL_ARGS`, `TOOL_CALL_END`, `TOOL_CALL_CHUNK` | `tool-call-start`, `tool-call-delta`, `tool-call` |
| `TOOL_CALL_RESULT`                                                      | `tool-result`                                     |
| `STATE_SNAPSHOT`, `STATE_DELTA`                                         | `state`, `state-patch`                            |
| Other activities and custom events                                      | `data`                                            |

The reader ignores only the events that mark structure: `TEXT_MESSAGE_START`,
`TEXT_MESSAGE_END`, `REASONING_START`, `REASONING_END`, `REASONING_MESSAGE_START`,
`REASONING_MESSAGE_END`, `STEP_STARTED` and `STEP_FINISHED`. It does not drop a value:

- Each other event (for example `MESSAGES_SNAPSHOT`, `RAW`, `REASONING_ENCRYPTED_VALUE` and the
  `SUBAGENT_*` events), a `TOOL_CALL_ARGS` for a call that it does not know, and an
  `ACTIVITY_DELTA` for an activity that does not exist, becomes a `data` event named
  `unconverted`. Its `data` is the event.
- An `ACTIVITY_DELTA` of another activity type patches the content of its snapshot. The reader
  gives the new content as `data`, with the same name and id as the snapshot.
- A problem in one event becomes a `data` event named `stream-error`, and the run continues: an
  item that is not JSON, a `marquetry.patch` with no patch, a delta that does not apply, and the
  arguments of a tool call that are not JSON. For the arguments, the tool part also gets
  `output-error`.
- As AG-UI says, a `STATE_DELTA` or an `ACTIVITY_DELTA` that is not a patch is fatal: it gives
  an `error` event. `error` is only for a failed run.

## The next run

`toAgUiInput(thread, { threadId, runId })` makes the `RunAgentInput` of AG-UI 1.0 for the
next run, with `protocolVersion: "1.0"` and the shared state of the thread.

- A tool call goes on its assistant message as a `toolCalls` entry.
- The output of a call goes in a `tool` message after it. An error or a denied call is a `tool`
  message with `error`.
- Reasoning, surfaces and data stay out, because AG-UI says that a client does not send its
  activities back.
- Pass `tools`, `context`, `forwardedProps` and `resume` in the options. The reader does not
  read the interrupts of `RUN_FINISHED` yet, so the app makes the `resume` entries itself.

## A chat transport

`agUiTransport(url, { threadId })` posts the `RunAgentInput` of `toAgUiInput` and reads the
event stream. Each send is a new run with a new run id. Give `runId` to make the ids yourself.

```ts
import { agUiTransport } from '@ember-marquetry/ag-ui'

const transport = agUiTransport('/agent', { threadId })
for await (const event of transport.send(thread, controller.signal)) {
  thread = reduceThread(thread, event)
}
```

A failed request gives an `error` event. An abort gives `finish` with `aborted: true`.
