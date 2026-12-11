---
'@ember-marquetry/core': minor
'@ember-marquetry/ember': minor
'@ember-marquetry/chat': minor
'@ember-marquetry/sse': minor
---

OpenTelemetry spans for a run and for each tool call, through `@opentelemetry/api` only.

`@ember-marquetry/core` has a new peer dependency: `@opentelemetry/api` (`^1.0.0`). Add it to
your app. With no OpenTelemetry SDK in the page, each call does nothing.

- `Generation` and `<Chat>` make one `marquetry.run` span for each run, with counts and the
  outcome (`done`, `error` or `aborted`).
- `<Chat>` makes one `execute_tool` span for each tool call of a run. An MCP App makes one for
  each tool call that it asks the host to run.
- `streamFrom` adds the W3C `traceparent` and `tracestate` headers of the active span to its
  request. The wire formats do not change.
- `@ember-marquetry/core` exports `TRACER_NAME`, `startRunSpan`, `traceAgentRun`,
  `traceToolCall` and `injectTraceContext`.

A span never holds a prompt, text of the model, a spec, the input or the output of a tool, or
the message of an error. Marquetry makes no model call, so it makes no `chat` span.
