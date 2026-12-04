# A2UI

`@ember-marquetry/a2ui` converts [A2UI](https://a2ui.org) v0.9 server messages to Marquetry spec
patches. With these patches, an Ember app can render the interface of an A2UI agent.

```bash
pnpm add @ember-marquetry/a2ui
```

```ts
import { createA2uiConverter } from '@ember-marquetry/a2ui'

const converter = createA2uiConverter()
for (const message of messages) {
  const { surfaceId, ops, issues, deleted } = converter.push(message)
  // Apply `ops` to the spec of the surface, or read converter.spec(surfaceId).
}
```

## The `/a2ui` catalog

The element types keep the A2UI names (`Text`, `Column`, `Button`).
`@ember-marquetry/joinery/a2ui` has a catalog and a registry for each component of the A2UI
basic catalog, on Joinery components. Use the catalog as it is. Do not merge it with the
Joinery catalog, because the two catalogs have the same names.

```ts
import { a2uiCatalog, a2uiEventHandler, a2uiRegistry } from '@ember-marquetry/joinery/a2ui'

const actions = {
  'a2ui.event': a2uiEventHandler(message => agent.send(message)),
  'a2ui.openUrl': ({ url }) => window.open(String(url), '_blank', 'noopener,noreferrer'),
}
```

## Try it

The converter reads three messages: `createSurface`, `updateComponents` and `updateDataModel`.
The name comes from the data model. Push **Follow**: `a2uiEventHandler` makes the client
message for the agent, and the example shows its `action`. The converter reports the `theme`
of `createSurface`, because the app applies a theme itself.

<Example @name="a2ui-surface" @title="An A2UI surface" />

## What it converts

| A2UI                                 | Marquetry                                               |
| ------------------------------------ | ------------------------------------------------------- |
| `createSurface`                      | An empty spec with the root `root`.                     |
| `updateComponents`                   | One `add` patch for each component.                     |
| `updateDataModel`                    | Patches to `/state`.                                    |
| `children: ["a", "b"]`, `child`      | `children`.                                             |
| `children: { componentId, path }`    | `children` with `repeat: { each: path }`.               |
| `tabs: [{ title, child }]`           | `props.tabs` for the titles, `children` for the panels. |
| `trigger`, `content` (Modal)         | `slots`.                                                |
| `{ "path": "/x" }`                   | `$state`, or `$bind` for the value of an input.         |
| `{ "path": "x" }` (relative)         | `$item`, or `$bindItem` for the value of an input.      |
| `formatString`                       | `$template`.                                            |
| `action.event`                       | The `a2ui.event` action.                                |
| `action.functionCall` with `openUrl` | The `a2ui.openUrl` action.                              |

## What it does not convert

The converter reports each of these in `issues`, and never drops a value silently:

- Function calls other than `formatString`, and a `formatString` that calls a function.
- `checks` on input components.
- A template with a relative path (a repeat inside a repeat).
- Function actions other than `openUrl`.
- `theme` and `sendDataModel` on `createSurface`.
- A child id that is not a string. A tab that is not an object or has no `child`.

`catalog.validate(spec)` gives a validation error for each value that the A2UI catalog does not
accept. Examples are `validationRegexp` of `TextField`, an `Icon` from an `svgPath`, and a media URL
that the URL rules refuse.
