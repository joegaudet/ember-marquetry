# AG-UI

`@ember-marquetry/ag-ui` reads an [AG-UI](https://docs.ag-ui.com) 1.0 event stream. It gives
Marquetry agent events: text, spec patches, tool calls and shared state.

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

- An activity with the `activityType` `marquetry`. The `ACTIVITY_SNAPSHOT` content is the spec,
  and each `ACTIVITY_DELTA` patch is a list of RFC 6902 operations on it. The `messageId` is
  the surface.
- A `CUSTOM` event with the name `marquetry.patch`. The value is one operation, a list, or
  `{ surfaceId, ops }`.

## Try it

`agUiTransport` posts the `RunAgentInput` of `toAgUiInput` and reads the event stream. This
example gives it a fake `fetch` with a recorded run: a text message, then a `marquetry`
activity.

<Example @name="ag-ui-transport" @title="agUiTransport with a recorded run" />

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
  `SUBAGENT_*` events) becomes a `data` event named `unconverted`. The reader does the same with a
  `TOOL_CALL_ARGS` for a call that it does not know. It also does the same with an `ACTIVITY_DELTA`
  for an activity that does not exist. The `data` of the new event is the original event.
- An `ACTIVITY_DELTA` of another activity type patches the content of its snapshot. The reader
  gives the new content as `data`, with the same name and id as the snapshot.
- A problem in one event becomes a `data` event named `stream-error`, and the run continues.
  Problems of this kind are an item that is not JSON and a `marquetry.patch` with no patch. A delta
  that does not apply is also a problem. The arguments of a tool call that are not JSON are a
  problem too. For the arguments, the tool part also gets `output-error`.
- As AG-UI says, a `STATE_DELTA` or an `ACTIVITY_DELTA` that is not a patch is fatal. It gives an
  `error` event. `error` is only for a failed run.

## The next run

`toAgUiInput(thread, { threadId, runId })` makes the `RunAgentInput` for the next run, with
`protocolVersion: "1.0"` and the shared state of the thread. Reasoning, surfaces and data stay
out, because AG-UI says that a client does not send its activities back. The reader does not
read the interrupts of `RUN_FINISHED` yet, so the app makes the `resume` entries itself.
