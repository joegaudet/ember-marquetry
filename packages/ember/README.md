# @ember-marquetry/ember

The Marquetry renderer for Ember. It renders a spec from `@ember-marquetry/core` with the
Glimmer components of a registry, while the spec streams.

```gts
import { Generation, Render, defineRegistry } from '@ember-marquetry/ember'

const registry = defineRegistry(catalog, { Text, Stack, Button })

export default class Assistant extends Component {
  generation = new Generation({ owner: this, catalog })
  actions = { save: params => this.store.save(params) }

  <template>
    <Render
      @spec={{this.generation.spec}}
      @catalog={{catalog}}
      @registry={{registry}}
      @streaming={{this.generation.isStreaming}}
      @actions={{this.actions}}
    />
  </template>
}
```

## The registry

`defineRegistry(catalog, components)` maps each component name of the catalog to a Glimmer
component. A name that is not there, a name that is not in the catalog, and a component with
other props are type errors. `mergeRegistries(a, b)` merges registries. The last one wins.

A registered component has the signature `MarquetryComponentSignature<Props>`:

| Argument    | Value                                                                         |
| ----------- | ----------------------------------------------------------------------------- |
| `@props`    | The props after the expressions resolve and the schema validates them.        |
| `@id`       | The id of the spec element.                                                   |
| `@element`  | The spec element as the model wrote it.                                       |
| `@emit`     | `(event, detail?)`: starts the actions that the spec lists under `on[event]`. |
| `@update`   | `(prop, value)`: writes the state that the prop binds to with `$bind`.        |
| `@bindings` | Prop name to state pointer.                                                   |
| `@slots`    | Slot name to a component that renders the children of the slot.               |
| `@child`    | A component that renders one child by id: `<@child @id="b" />`. For tabs.     |
| `@report`   | `(message, issues?)`: reports a problem to `@onError`. The element renders.   |
| `{{yield}}` | The children of the element.                                                  |

Put `...attributes` on the root element of the component. `<Render>` sends
`data-test-mq-element="<id>"` through it, and the test harness finds the element with it.

## `<Render>`

- `@spec`, `@catalog`, `@registry`: necessary.
- `@streaming`: true while the stream is open. An element that did not arrive yet shows a
  skeleton. When it is false, such an element shows the fallback.
- State: pass `@state` and `@onStateChange(state, patches)` to control the state. Without
  `@state`, the component keeps the state. It starts from `@defaultState`, or from `spec.state`.
  When a later spec has a different `state`, the difference applies to the state.
- `@actions`: catalog action name to handler `(params, context) => result`.
- `@onAction(event)`: runs after each action, with `{ action, params, elementId, event, detail }`
  and `result` or `error`.
- `@onError(error)`: gets a `MarquetryError` with `code`, `elementId`, `action` and `issues`.
- `@Fallback`, `@Skeleton`, `@Confirm`: components that replace the built-in ones.
- `@fallbackLabel`, `@skeletonLabel`, `@confirmTitle`, `@confirmLabel`, `@cancelLabel`: the
  built-in strings.

### Rules

- The props resolve against the state, then the catalog repairs them. An element that stays
  not valid shows the fallback. `@onError` runs one time for each element and cause.
- `visible` false renders nothing. `repeat` renders the children one time for each item.
- The `@props` object keeps its identity when a state change does not change the props.
- A cycle, or a child that does not exist when the stream is closed, shows the fallback.
- A spec with no root renders nothing. While the stream is open, it shows a skeleton.
- The renderer never renders HTML from the spec, and it compiles no template at runtime.

### Actions

The actions of an event run in order. A state action (`state.set` and the others) changes the
state. For a catalog action, the params resolve and the schema validates them. An action with
`confirm` then shows a dialog. The handler runs last.

These stop the rest of the list: params that are not valid, an action with no handler, a
refused confirm, and a handler that throws or rejects. The check for the handler comes before
the dialog, so the user does not confirm an action that cannot run.

### No error boundary

Ember has no error boundary. When a registered component throws while it renders, `<Render>`
cannot catch the error, and the fallback does not show. The checks above run before a component
renders, so a spec that is not valid does not cause this. An error in the code of a component
does.

## `Generation`

`new Generation({ owner, catalog, mixed, spec })` runs one generation. Its state is a Switchyard
machine with the states `Idle`, `Streaming`, `Done`, `Error` and `Aborted` (`GenerationState`).

- `run(source)`: `source` is an `AsyncIterable` or a `ReadableStream` of strings or bytes, or a
  function `(signal) => source`. A second `run` aborts the first.
- `abort()`: aborts the signal and stops the read. `reset()`: goes back to `Idle`.
- Tracked: `status`, `isStreaming`, `spec`, `text` (mixed mode), `errors` (bad lines),
  `patches` (each patch with its line number), `error` (what the source threw) and `issues`
  (from the catalog).
- The destruction of `owner` aborts the run.

In tests, `settled()` waits for the end of the stream.

## With or without Veneer

[Veneer](https://joegaudet.com/veneer/) is a downstream distribution of Ember. It is optional:
Marquetry does not import it, and each example also works on stock Ember. Veneer is not released
yet, so no Veneer package is on npm, RubyGems or PyPI.

### The actions in the template

Without Veneer (stock Ember):

```gts
import { hash } from '@ember/helper'

<template>
  <Render
    @spec={{this.generation.spec}}
    @catalog={{catalog}}
    @registry={{registry}}
    @streaming={{this.generation.isStreaming}}
    @actions={{hash save=this.save cancel=this.cancel}}
  />
</template>
```

With Veneer:

<!-- prettier-ignore -->
```gts
<template>
  <Render
    @spec={{this.generation.spec}}
    @catalog={{catalog}}
    @registry={{registry}}
    @streaming={{this.generation.isStreaming}}
    @actions={{ { save: this.save, cancel: this.cancel } }}
  />
</template>
```

The Vite plugin `veneerLiterals()` changes the literal to the `(hash)` call of the first example,
so `<Render>` gets the same object. Make each handler an arrow function, so that it keeps `this`.
Before ember-source 7.1, `hash` is not a keyword: use `veneerLiterals({ importHelpers: true })`.

### A saved spec from Rails or Django

A spec is data, so a host can keep it and send it again. Without Veneer (stock Ember), the route
fetches the spec:

```ts
export default class ReportRoute extends Route {
  async model({ id }: { id: string }): Promise<Spec> {
    return (await fetch(`/api/reports/${id}`)).json()
  }
}
```

With Veneer, the Rails action (in a controller that includes `Veneer::Rendering`) sends the spec
as a prop. `veneer_django.render(request, props)` does the same in Django. The route uses the
prop on the first visit, and fetches on a later visit:

```ruby
def show
  render_veneer(props: { spec: Report.find(params[:id]).spec })
end
```

```ts
export default class ReportRoute extends Route {
  @service declare veneer: VeneerService

  async model({ id }: { id: string }): Promise<Spec> {
    return this.veneer.take<Spec>('spec') ?? (await fetch(`/api/reports/${id}`)).json()
  }
}
```

The template is the same: `<Render @spec={{@model}} @catalog={{catalog}} @registry={{registry}} />`.
The server render of Marquetry is not tested yet. The built-in `<Confirm>` opens its dialog with
`showModal()`, a browser API.

## Translations

Each built-in string is in `messages`. An app that registers `translator:main`, as for Joinery,
translates them. Without a translator, the strings are English. An argument wins over both.
