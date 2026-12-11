# @ember-marquetry/core

The part of [Marquetry](https://ember-workbench.dev/marquetry/) that has no framework: the
spec, the stream compiler, the expressions, the catalog and the prompt. It runs in the browser
and in Node.

```bash
pnpm add @ember-marquetry/core
```

## The spec

A spec is a flat map of elements, the id of the root, and the state.

```ts
const spec: Spec = {
  root: 'main',
  elements: {
    main: { type: 'Stack', props: { gap: 4 }, children: ['title'] },
    title: { type: 'Heading', props: { text: { $state: '/user/name' } } },
  },
  state: { user: { name: 'Ada' } },
}
```

A model does not write the spec as one object. It writes JSON Lines, and each line is one
[RFC 6902](https://www.rfc-editor.org/rfc/rfc6902) patch operation. The interface then shows
while the model writes.

```ts
import { createSpecStream } from '@ember-marquetry/core'

const stream = createSpecStream()
for await (const chunk of response) stream.push(chunk) // chunks can divide a line
stream.end()
stream.spec // the spec so far; each patch makes a new object
stream.errors // lines that were not valid; a bad line never stops the stream
```

With `createSpecStream({ mixed: true })`, a line that is not a patch is text for the user, so
a model can write prose and a spec in one reply.

## The catalog

The catalog is the list of what a model can render and do. Each component has a
[Standard Schema](https://standardschema.dev) for its props (zod, valibot, ArkType).

```ts
import { defineCatalog } from '@ember-marquetry/core'
import { z } from 'zod'

export const catalog = defineCatalog({
  components: {
    Heading: {
      description: 'A heading.',
      props: z.strictObject({ text: z.string() }),
    },
    Stack: {
      description: 'Children in a column.',
      props: z.strictObject({ gap: z.number().optional() }),
      children: true,
    },
    Button: {
      description: 'A button.',
      props: z.strictObject({ label: z.string() }),
      events: ['press'],
    },
  },
  actions: {
    saveUser: {
      description: 'Saves the user.',
      params: z.object({ id: z.string() }),
      confirm: true,
    },
  },
})
```

| Method                                 |                                                                         |
| -------------------------------------- | ----------------------------------------------------------------------- |
| `catalog.prompt({ rules })`            | The system prompt that teaches a model the format and this catalog.     |
| `catalog.jsonSchema()`                 | A JSON Schema for a complete spec, for tool definitions.                |
| `catalog.validate(spec)`               | The issues of a spec. `{ partial: true }` while the stream is open.     |
| `catalog.repair(spec)`                 | Removes unknown props, coerces simple types, removes broken references. |
| `catalog.validateProps(type, props)`   | Checks resolved props. The renderer calls it for each element.          |
| `catalog.validateAction(name, params)` | Checks the params of an action before it runs.                          |
| `catalog.pick(names)`                  | A smaller catalog, so a request sends a shorter prompt.                 |
| `mergeCatalogs(a, b)`                  | One catalog from many. The last one wins.                               |

## Expressions

A prop value is a literal or an expression. Expressions are data: Marquetry reads the state and
never runs code from the model.

| Expression                               |                                                 |
| ---------------------------------------- | ----------------------------------------------- |
| `{ "$state": "/path" }`                  | Reads the state at a JSON pointer.              |
| `{ "$bind": "/path" }`                   | Reads the state, and writes it from a control.  |
| `{ "$item": "/field" }`                  | Reads the current item of a `repeat`.           |
| `{ "$bindItem": "/field" }`              | Binds a control to a field of the current item. |
| `{ "$index": true }`                     | The index of the current item.                  |
| `{ "$cond": c, "$then": a, "$else": b }` | Selects a value.                                |
| `{ "$template": "Hello ${/user/name}" }` | Fills a text. `\${` writes a literal `${`.      |

A condition is a value, or one of `eq`, `neq`, `gt`, `gte`, `lt`, `lte`, `and`, `or`, `not`.
An element with `visible` shows only while the condition is true. An element with
`repeat: { each: "/path" }` renders its children one time for each item of that list.

## Actions

An element starts an action from an event: `"on": { "press": { "action": "saveUser", "params": {} } }`.
Only catalog actions and the state actions run. The state actions are `state.set`,
`state.toggle`, `state.push` and `state.remove`.

## Safety

- A pointer never reads or writes `__proto__`, `constructor` or `prototype`.
- A patch that makes the document not a spec does not apply.
- The catalog refuses a component, a prop, an event or an action that it does not list.

## Agent events and threads

The adapters (`@ember-marquetry/ai-sdk`, `@ember-marquetry/ag-ui`) give `AgentEvent`s: text,
reasoning, spec patches, tool calls, data and shared state, in one shape for each transport.
`reduceThread` turns them into a chat thread.

```ts
import { addUserMessage, emptyThread, reduceThread } from '@ember-marquetry/core'

let thread = addUserMessage(emptyThread(), 'Show the sales for this week')
for await (const event of aiSdkEvents(parts)) thread = reduceThread(thread, event)

thread.messages // user and assistant messages, each with parts
thread.status // 'idle' | 'streaming' | 'done' | 'error' | 'aborted'
```

A message part is `text`, `reasoning`, `surface` (a spec that the agent builds, with the patches
that did not apply), `tool` (a tool call from `input-streaming` to `output-available` or
`output-error`, or `approval-requested`) or `data`. A spec patch or a tool result for a surface
or a call of an earlier message changes that message. Transient data does not go in the thread.

`reduceThread` does not change its input. Only the objects on the path to a change are new, so
a renderer can compare identities.

## Validation from JSON Schema

A model can write the rules of a form as JSON Schema. `compileJsonSchema(schema)` makes a
Standard Schema validator from it, so Formwright and the catalog can use it.

```ts
const { validator, issues } = compileJsonSchema({
  type: 'object',
  required: ['email'],
  properties: { email: { type: 'string', format: 'email' }, age: { type: 'integer', minimum: 18 } },
})
```

It reads `type`, `required`, `properties`, `additionalProperties`, `items`, `enum`, `const`, the
length, number and item limits, `uniqueItems`, and the formats `email`, `uri` (http and https),
`date`, `date-time` and `time`. It does not read `pattern`, because a regular expression from a
model can stop the page. It also does not read references or combinators. Each keyword that it
does not read is in `issues`, and a schema deeper than 32 levels checks nothing. Pass
`{ messages }` to translate the messages. The server must validate the data again.

## Telemetry

Marquetry makes OpenTelemetry spans with `@opentelemetry/api`, a peer dependency. With no
OpenTelemetry SDK in the page, each call does nothing.

```bash
pnpm add @opentelemetry/api
```

- `TRACER_NAME` is the name of the tracer: `@ember-marquetry/core`.
- `startRunSpan(kind)` starts the `marquetry.run` span of one run. `Generation` uses it.
- `traceAgentRun(events, signal, { toolNames })` gives the events of an agent run unchanged. It
  makes the run span, and one `execute_tool` span for each tool call. `<Chat>` uses it.
- `traceToolCall(toolName, call)` makes an `execute_tool` span around a tool call that the
  browser runs.
- `injectTraceContext(headers)` adds the W3C `traceparent` header of the active span to the
  headers of a request. `streamFrom` of `@ember-marquetry/sse` uses it.

A span holds names, counts and an outcome. It never holds a prompt, text of the model, a spec,
the input or the output of a tool, or the message of an error. Marquetry makes no model call,
so it makes no `chat` span: your server makes that span. The guide has the list of the
attributes: [Telemetry](https://ember-workbench.dev/marquetry/guide/production/telemetry).
