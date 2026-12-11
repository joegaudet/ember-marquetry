# Telemetry

Marquetry makes [OpenTelemetry](https://opentelemetry.io/) spans in the browser. It uses only
`@opentelemetry/api`, which is a peer dependency of `@ember-marquetry/core`. With no
OpenTelemetry SDK in the page, each call does nothing, and Marquetry behaves as before.

```bash
pnpm add @opentelemetry/api
```

To record the spans, register a tracer provider of an OpenTelemetry SDK in your app. Marquetry
has no SDK, no exporter and no setting for telemetry.

## The spans

The name of the tracer is `TRACER_NAME` of `@ember-marquetry/core`: `@ember-marquetry/core`.

| Span                  | When                                                                                                      |
| --------------------- | --------------------------------------------------------------------------------------------------------- |
| `marquetry.run`       | One run of a `Generation` or of `<Chat>`: from the start of the stream to its end, its error or its abort |
| `execute_tool <tool>` | One tool call that a `<Chat>` run shows. It is a child of the run span                                    |
| `execute_tool <tool>` | One tool call that an MCP App asks the host to run (`@onCallTool`)                                        |

Marquetry makes no model call. Thus it makes no `chat` span of the OpenTelemetry GenAI
conventions. Your server calls the model, and your server makes that span.

A tool span starts at the first event of the tool call. It ends at the result of the tool. A
tool that has no result at the end of the run waits for the user or for the app. Its span ends
with the run.

## The attributes

| Attribute                          | Span | Value                                                                                                            |
| ---------------------------------- | ---- | ---------------------------------------------------------------------------------------------------------------- |
| `marquetry.run.kind`               | Run  | `generation` or `chat`                                                                                           |
| `marquetry.run.outcome`            | Run  | `done`, `error` or `aborted`                                                                                     |
| `marquetry.run.patch_count`        | Run  | The number of spec patches                                                                                       |
| `marquetry.run.stream_error_count` | Run  | `Generation` only: the number of lines that are not valid                                                        |
| `marquetry.run.event_count`        | Run  | `<Chat>` only: the number of agent events                                                                        |
| `marquetry.run.tool_call_count`    | Run  | `<Chat>` only: the number of tool calls                                                                          |
| `gen_ai.operation.name`            | Tool | `execute_tool`                                                                                                   |
| `gen_ai.tool.name`                 | Tool | The tool name, for a tool that the app registers                                                                 |
| `gen_ai.tool.call.id`              | Tool | The id of the tool call in the stream                                                                            |
| `marquetry.tool.status`            | Tool | The status of the tool part at the end of the span, such as `output-available`                                   |
| `error.type`                       | Both | The class name of the error, `agent_error` for an `error` event, or `tool_error` for a tool result with an error |

## No content

A span holds names, counts and an outcome. It never holds a prompt, text of the model, a spec,
the input or the output of a tool, or the message of an error. The status of a span that fails
is `ERROR` with no message.

A tool name from the stream can be text of the model. Thus a tool name goes into a span only
for a tool that the app registers: a key of `@toolComponents`, or a tool of `@mcpApps`. The span
of another tool has the name `execute_tool`, and no `gen_ai.tool.name`.

## Trace context

`streamFrom` adds the W3C `traceparent` and `tracestate` headers of the active span to its
request. The transports `jsonlTransport`, `agUiTransport` and `aiSdkTransport` use `streamFrom`,
so they send the headers also. A header that you set stays. The body of the request does not
change.

A run calls its source with the run span as the active span. Thus the request carries the
trace context of the run when the SDK has a propagator and a context manager. The span of the
model call on your server is then a part of the same trace.

For a request that your code makes, `injectTraceContext` gives the same headers:

```ts
import { injectTraceContext } from '@ember-marquetry/core'

generation.run(async signal => {
  const headers = injectTraceContext({ accept: 'application/jsonl' })
  const response = await fetch('/api/generate', { signal, headers })
  return response.body!
})
```

## Your own run

`traceAgentRun` makes the same spans for a stream of agent events that you read without
`<Chat>`. `startRunSpan` makes the run span for a stream that you read without `Generation`.

```ts
import { traceAgentRun } from '@ember-marquetry/core'

for await (const event of traceAgentRun(transport.send(thread, signal), signal)) {
  thread = reduceThread(thread, event)
}
```
