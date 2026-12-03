---
name: marquetry
description: Use when you build or change generative UI in an Ember app with Marquetry (@ember-marquetry/*) - a catalog, a registry component, a <Render> call, a stream from a model endpoint, an action, or a test of one of these.
---

# Marquetry: generative UI for Ember

A model streams a JSON spec. A catalog limits what the spec can contain. `<Render>` shows the
spec with Glimmer components while it streams.

## The parts

| Package                         | What it has                                                          |
| ------------------------------- | -------------------------------------------------------------------- |
| `@ember-marquetry/core`         | `defineCatalog`, `createSpecStream`, expressions, `catalog.prompt()` |
| `@ember-marquetry/ember`        | `<Render>`, `defineRegistry`, `Generation`                           |
| `@ember-marquetry/sse`          | `streamFrom(url, options)`, `jsonlTransport(url)`                    |
| `@ember-marquetry/formwright`   | `Form`, `Field` and `Fieldset` with validation                       |
| `@ember-marquetry/test-support` | `RenderHarness`, `ConfirmHarness`, `scriptedStream`, `streamOf`      |
| `@ember-marquetry/ai-sdk`       | `aiSdkEvents`, `aiSdkTransport` for the Vercel AI SDK                |
| `@ember-marquetry/ag-ui`        | `agUiEvents`, `agUiTransport` for AG-UI 1.0                          |
| `@ember-marquetry/a2ui`         | `createA2uiConverter` for A2UI v0.9 messages                         |
| `@ember-marquetry/joinery`      | The Joinery catalog and registry; `/a2ui` for the A2UI basic catalog |
| `@ember-marquetry/chat`         | `<Chat>` with a transport, tool approvals and `<McpApp>`             |
| `@ember-marquetry/markdown`     | `createMarkdownStream`: streamed markdown with no HTML               |
| `@ember-marquetry/mcp-apps`     | `createAppHost` and `createProxyPage` for MCP Apps                   |
| `@ember-marquetry/inspector`    | `<Inspector>`: the spec, the patches, the state and the problems     |

The server and the client must use the same catalog. The server sends `catalog.prompt()` as
the system prompt. The client validates each element with the catalog before it renders.

## Start with the Joinery catalog

Most apps do not write a catalog. They use the ready one, and add their actions:

```ts
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { createJoineryCatalog, registry } from '@ember-marquetry/joinery'

const joinery = createJoineryCatalog({ urls: { hosts: ['example.com'] } })
export const catalog = mergeCatalogs(
  joinery,
  defineCatalog({ components: {}, actions: { saveUser: { description: 'Saves the user.' } } }),
)
export { registry }
```

- Pass `<Confirm>` from `@ember-marquetry/joinery` as `@Confirm` of `<Render>`.
- Send a smaller prompt with `catalog.pick([...])`. The full catalog is about 13,000 tokens.
- Layout: `Stack`, `Grid` and `Split`; the templates `DashboardPage`, `DetailPage` and
  `WizardPage`; and `GridAreas` with `GridArea` children for a free grid.
- Fixed parts of a component are props and named slots (a `trigger` slot for overlays).
  Repeated parts with content are child elements (`Tabs` with `Tab`). Plain data is a list prop
  (`options`, `items`, `groups`).
- A selection writes the bound prop, then emits the event: bind `selected` with `$bind`, and
  read it with `$state` in the action.

## Write a catalog

```ts
import { defineCatalog } from '@ember-marquetry/core'
import { z } from 'zod'

export const catalog = defineCatalog({
  components: {
    Stack: {
      description: 'Children in a column.',
      props: z.strictObject({ gap: z.number().int().min(0).max(12).optional() }),
      children: true,
    },
    TextField: {
      description: 'A text input. Bind `value` with $bind.',
      props: z.strictObject({ label: z.string(), value: z.string().optional() }),
      events: ['change'],
    },
    Button: {
      description: 'A button. Its "press" event starts an action.',
      props: z.strictObject({ label: z.string() }),
      events: ['press'],
    },
  },
  actions: {
    saveUser: {
      description: 'Saves the user.',
      params: z.strictObject({ id: z.string() }),
      confirm: true,
    },
  },
})
```

Rules for a catalog:

- Write a `description` for each component and action. The model selects with it.
- Use `z.strictObject`, so the catalog refuses and repairs props that the model invents.
- Limit each prop: enums, `min`, `max`. Do not accept free CSS, class names or HTML.
- Declare `children: true`, `slots: [...]` and `events: [...]`. The catalog refuses the others.
- Do not start an action name with `state.`. Those names are the state actions.
- Set `confirm: true` on an action that changes or deletes data.

## Write a registry component

```gts
import type { TOC } from '@ember/component/template-only'
import { on } from '@ember/modifier'
import { fn } from '@ember/helper'
import { defineRegistry, type MarquetryComponentSignature } from '@ember-marquetry/ember'

const Button: TOC<MarquetryComponentSignature<{ label: string }>> = <template>
  <button type="button" ...attributes {{on "click" (fn @emit "press")}}>{{@props.label}}</button>
</template>

export const registry = defineRegistry(catalog, { Stack, TextField, Button })
```

Rules for a registry component:

- Put `...attributes` on the root element. The harness finds the element through it.
- Read values from `@props`. They are already resolved and validated.
- Call `@update('value', next)` to write a prop that the spec binds with `$bind`.
- Call `@emit('press')` to start the actions of an event.
- Render children with `{{yield}}`, and a slot with `<@slots.header />`.
- Never render HTML from a prop: no `{{{ }}}` and no `htmlSafe` on a prop value.

## Render a stream

```gts
import Component from '@glimmer/component'
import { Generation, Render } from '@ember-marquetry/ember'
import { streamFrom } from '@ember-marquetry/sse'

export default class Assistant extends Component {
  generation = new Generation({ owner: this, catalog })

  actions = { saveUser: ({ id }) => this.users.save(id) }

  ask = (prompt: string) =>
    this.generation.run(
      streamFrom('/api/ui', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ prompt }),
      }),
    )

  <template>
    <Render
      @spec={{this.generation.spec}}
      @catalog={{catalog}}
      @registry={{registry}}
      @streaming={{this.generation.isStreaming}}
      @actions={{this.actions}}
      @onError={{this.report}}
    />
  </template>
}
```

- `generation.status` is `Idle`, `Streaming`, `Done`, `Error` or `Aborted`.
- `generation.abort()` stops the request. A second `run` aborts the first.
- State is uncontrolled by default. Pass `@state` and `@onStateChange` to control it.

## What a model writes

Each line is one RFC 6902 patch operation on `{ root, elements, state }`:

```
{"op":"add","path":"/root","value":"main"}
{"op":"add","path":"/elements/main","value":{"type":"Stack","children":["name","save"]}}
{"op":"add","path":"/elements/name","value":{"type":"TextField","props":{"label":"Name","value":{"$bind":"/user/name"}}}}
{"op":"add","path":"/elements/save","value":{"type":"Button","props":{"label":"Save"},"on":{"press":{"action":"saveUser","params":{"id":{"$state":"/user/id"}}}}}}
{"op":"add","path":"/state/user","value":{"id":"7","name":"Ada"}}
```

Expressions in props: `$state`, `$bind`, `$item`, `$bindItem`, `$index`, `$cond` with `$then`
and `$else`, `$template`. An element can have `visible` (a condition) and `repeat`
(`{ "each": "/list", "key": "id" }`).

## Forms

Use `@ember-marquetry/formwright` for a form that validates. Use Formwright `^1.3.0`, not 2.x.

- Call `setupMarquetryForms()` one time at boot.
- Merge `createFormwrightCatalog({ validators })` with the Joinery catalog, and
  `formwrightRegistry` with the Joinery registry.
- A `Form` binds its `model` with `$bind`. Each `Field` has `for`, a dot path in the model.
- Validation comes from three sources: a named validator of the app, a JSON Schema in
  `schema`, and the rules of each field (`required`, `min`, `max`, `format`).
- A valid submit writes the model to the state, then emits `submit`. A submit with errors
  emits `invalid`.

## Chat threads

`reduceThread` from `@ember-marquetry/core` turns the events of an adapter into messages. A
part is `text`, `reasoning`, `surface` (a spec to render), `tool` or `data`.

```ts
const transport = aiSdkTransport('/api/chat', { chatId }) // or agUiTransport, jsonlTransport
let thread = addUserMessage(emptyThread(), prompt)
for await (const event of transport.send(thread, controller.signal)) {
  thread = reduceThread(thread, event)
}
// The next send posts the whole thread again.
```

- Answer an approval with `answerToolApproval(thread, approvalId, approved)`.
- Give the output of a tool that the app runs with `addToolOutput(thread, toolCallId, { output })`.
- Render `text` parts with `createMarkdownStream` from `@ember-marquetry/markdown`. Pass the
  URL check of the catalog as `isSafeUrl`, so chat links and catalog links use one policy.

## MCP Apps

An MCP App needs a second origin. Serve the page from `createProxyPage({ hostOrigins })` on it,
and use `createAppHost` in the app. The host refuses a proxy on its own origin, and it refuses
each request of the app that has no handler.

## Test it

No test calls a model. Use the scripted stream and the harness.

```gts
import { render, settled } from '@ember/test-helpers'
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'

const stream = scriptedStream()
generation.run(stream)
stream.push({ op: 'add', path: '/root', value: 'main' })
stream.push({ op: 'add', path: '/elements/main', value: { type: 'Button', props: { label: 'Save' } } })
stream.end()
await settled()

const spec = new RenderHarness()
await spec.text('main').should.equal('Save')
await spec.read('fallbacks').should.eql([])
```

- Write the test first, and see it fail.
- Assert with `should` (`@harnessed-ts/should/register` in `tests/test-helper.ts`), not with
  `assert`.
- End each render test with an axe audit (`a11yAudit` from ember-a11y-testing).
- Test the fallback: a spec with an unknown type, and props that the schema refuses.
- Test a confirm action with `harness.confirm()` and `harness.cancel()`.

## Safety rules

- Never render HTML from a spec, and never compile a template at runtime.
- Keep the API key of the model on the server. Do not send it to the browser.
- Only catalog actions run. Validate the params again on the server.
- A URL prop needs a check of its scheme and host before a component uses it.
- An adapter reports what it did not convert in `issues`. Read them.
