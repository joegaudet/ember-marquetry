# Inspector

`@ember-marquetry/inspector` is a dev panel for `<Render>`. It shows:

- **Spec:** the tree of the elements from the root, and the spec as JSON.
- **Patches:** each patch of the stream, with its line number.
- **State:** the state after each change.
- **Problems:** the stream errors, the validation issues, the repairs, and the errors that
  `<Render>` gave to `@onError`.

The panel uses Joinery components. Each value shows as text. The panel never renders HTML from
a spec.

```bash
pnpm add -D @ember-marquetry/inspector
```

## Try it

Give the inspector the same spec as `<Render>`. A `Generation` has the patches and the stream
errors. Keep the state from `@onStateChange` and the errors from `@onError`, and give them to
the inspector too.

<Example @name="inspector-panel" @title="The inspector beside a render" @fullWidth={{true}} />

## Arguments

| Argument        | Value                                                                            |
| --------------- | -------------------------------------------------------------------------------- |
| `@spec`         | The spec. Required.                                                              |
| `@catalog`      | Optional. With a catalog, the panel shows the validation issues and the repairs. |
| `@streaming`    | True while the stream is open. Then the validation accepts a partial spec.       |
| `@patches`      | `generation.patches`: each patch with its line number.                           |
| `@streamErrors` | `generation.errors`: the lines that are not valid patches.                       |
| `@state`        | The state from `@onStateChange`. Default: the state of the spec.                 |
| `@errors`       | The errors from `@onError`.                                                      |
| `@label`        | The accessible name of the panel. Default: "Marquetry inspector".                |

`specTree(spec)` gives the tree of a spec, and `problems({ … })` gives the list of problems.
Use them in a test or in a log.

## Test support

`InspectorHarness` of `@ember-marquetry/inspector/test-support` reads the panel. A tab shows its
content only when it is selected, so select the tab before you read its values.

```ts
const inspector = new InspectorHarness()
await inspector.select('patches')
await inspector.read('patches').should.deep.include({ line: 1, op: 'add', path: '/root' })
```
