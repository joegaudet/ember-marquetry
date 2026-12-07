# Forms

A model writes `Form`, `Field` and `Fieldset` elements in a spec. `<Render>` shows them as a
[Formwright](https://joegaudet.com/ember-formwright/) form with the controls and the field
layout of Joinery. The package is `@ember-marquetry/formwright`.

## Install

```bash
pnpm add @ember-marquetry/formwright @ember-marquetry/joinery @ember-formwright/ember@^1.3.0 \
  @ember-joinery/formwright @ember-joinery/ember
pnpm add -D @ember-formwright/test-support@^1.3.0
```

Use Formwright 1.3. Do not use 2.0. With two copies of Formwright, the bridge registers its controls in one
copy. The form looks for them in the other copy. Call `setupMarquetryForms()` one time, at boot: see
[Installation](/getting-started/installation.md#forms-setupmarquetryforms).

## Merge the catalogs

```ts
import { mergeCatalogs } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { createFormwrightCatalog, formwrightRegistry } from '@ember-marquetry/formwright'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'
import { z } from 'zod'

const signup = z.object({ email: z.string().email() })

export const catalog = mergeCatalogs(joinery, createFormwrightCatalog({ validators: { signup } }))
export const registry = mergeRegistries(joineryRegistry, formwrightRegistry)
```

`formwrightCatalog` is the catalog with no validators of the app.

## The elements

| Element    | Children                                         | Events                       |
| ---------- | ------------------------------------------------ | ---------------------------- |
| `Form`     | `Field`, `Fieldset` and the Joinery layout parts | `submit`, `reset`, `invalid` |
| `Field`    | none                                             | none                         |
| `Fieldset` | `Field` and the Joinery layout parts             | none                         |

- `Form` takes `submitLabel`, `model` (bind it with `$bind`), and optional `name`, `title`,
  `description`, `resetLabel`, `layout`, `schema`, `validator` and `disabled`.
- `Field` takes `for` (a dot path) and `label`. Its optional props are `hint`, `placeholder`,
  `control`, `options`, the rule props, `disabled` and `readonly`.
- `Fieldset` takes `legend`. It is a visual group only.
- A `Field` that is not in a `Form` renders nothing and reports to `@onError`.

## Validation

A submit runs three sources, in this order:

1. The validator of the app that `validator` names.
2. The JSON Schema in `schema`, through `compileJsonSchema`.
3. The rules of each `Field`: `required`, `min`, `max`, `minLength`, `maxLength` and `format`.

All three run. For each path, the form shows the first message. The server must validate the
data again.

## Try it

Push **Play the recording**: `recordings/signup-form.json` builds the form. Push **Sign up** with no
data, and the form shows the errors. Fill in the fields. Accept the terms. The submit writes the
data to the state, then starts the `createAccount` action.

<Example @name="forms-signup" @title="A recorded sign-up form" />

## State and submit

- The form edits a copy of the object that `model` binds to. The state does not change while
  the user types.
- A valid submit writes a copy to the state, then starts the actions of `submit`.
- A submit with errors starts the actions of `invalid`.
- Reset makes a new copy from the state, then starts the actions of `reset`.

## Tests

Use `FormHarness` of `@ember-formwright/test-support`, the field harnesses of
`@ember-joinery/formwright/test-support`, and `FieldsetHarness` of
`@ember-marquetry/formwright/test-support`. `Form` uses `name`, or the element id, as the name
of the Formwright form.
