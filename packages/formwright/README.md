# @ember-marquetry/formwright

Forms for [Marquetry](https://ember-workbench.dev/marquetry/). A model writes `Form`, `Field`
and `Fieldset` elements in a spec. `<Render>` shows them as a
[Formwright](https://ember-workbench.dev/ember-formwright/) form with the controls and the field
layout of [Joinery](https://ember-workbench.dev/ember-joinery/).

## Install

```bash
pnpm add @ember-marquetry/formwright @ember-marquetry/joinery @ember-formwright/ember@^1.3.0 \
  @ember-joinery/formwright @ember-joinery/ember
pnpm add -D @ember-formwright/test-support@^1.3.0
```

Use Formwright 1.3, not 2.0. `@ember-joinery/formwright` needs `^1.3.0`. With two copies of
Formwright, the bridge registers its controls in one copy, and the form looks for them in the
other copy.

Register Joinery's controls and field layouts with Formwright one time, at boot, for example
in `app/app.ts`:

```ts
import { setupMarquetryForms } from '@ember-marquetry/formwright'

setupMarquetryForms()
```

`setupMarquetryForms()` calls `registerJoineryControls()` and `registerJoineryLayouts()` of
`@ember-joinery/formwright`. It does not change the default layout of the other forms of the
app. If the app calls `setupJoineryForms()`, it does not need `setupMarquetryForms()`.

## Use it with `<Render>`

Merge the form catalog and registry with the Joinery ones.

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

`formwrightCatalog` is the catalog with no validators of the app. `formwrightRegistry` renders
each catalog that `createFormwrightCatalog` makes.

A spec for a form:

```json
{
  "root": "form",
  "state": { "signup": { "email": "", "age": null } },
  "elements": {
    "form": {
      "type": "Form",
      "props": {
        "title": "Create an account",
        "submitLabel": "Sign up",
        "model": { "$bind": "/signup" },
        "validator": "signup",
        "schema": { "type": "object", "properties": { "age": { "minimum": 18 } } }
      },
      "children": ["email", "age"],
      "on": {
        "submit": {
          "action": "createAccount",
          "params": { "email": { "$state": "/signup/email" } }
        }
      }
    },
    "email": {
      "type": "Field",
      "props": { "for": "email", "label": "Email", "required": true, "format": "email" }
    },
    "age": { "type": "Field", "props": { "for": "age", "label": "Age", "control": "number" } }
  }
}
```

## The elements

| Element    | Props                                                                                                                                                                                                      | Children                                         | Events                       |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------ | ---------------------------- |
| `Form`     | `submitLabel`, `model`, `name?`, `title?`, `description?`, `resetLabel?`, `layout?` (`vertical`, `horizontal`, `responsive`), `schema?`, `validator?`, `disabled?`                                         | `Field`, `Fieldset` and the Joinery layout parts | `submit`, `reset`, `invalid` |
| `Field`    | `for` (a dot path), `label`, `hint?`, `placeholder?`, `control?`, `options?` (`{ value, label }[]`), `required?`, `min?`, `max?`, `step?`, `minLength?`, `maxLength?`, `format?`, `disabled?`, `readonly?` | none                                             | none                         |
| `Fieldset` | `legend`                                                                                                                                                                                                   | `Field` and the Joinery layout parts             | none                         |

- `validator` is in the catalog only when the catalog has validators. Its value is an enum of
  their names. The component gets the validator itself.
- `control` is one of the names that `@ember-joinery/formwright` registers (`CONTROL_NAMES`).
  The default is `input`. A field with `options` stores the `value` of the option.
- `Fieldset` is a visual group only. Each `Field` in it uses a full path from the model of the
  form, for example `address.city`. Formwright has nested forms, but each nested form has its
  own model and validator, and that makes a spec more difficult for a model to write.
- A `Field` that is not in a `Form` renders nothing and reports to `@onError`.

## Validation

A submit runs three sources, in this order:

1. The validator of the app that `validator` names.
2. The JSON Schema in `schema`, through `compileJsonSchema` of `@ember-marquetry/core`.
3. The rules of each `Field`. The rule props become one JSON Schema for the model.

The three sources make one Standard Schema validator for Formwright. All three run. For each
path, the form shows the first message, in the order of the sources. `combineValidators` and
`rulesSchema` are exported.

| Rule prop                | JSON Schema                     |
| ------------------------ | ------------------------------- |
| `required`               | `required` on the parent object |
| `min`, `max` (a number)  | `minimum`, `maximum`            |
| `minLength`, `maxLength` | `minLength`, `maxLength`        |
| `format`                 | `format`                        |

- `step`, and a `min` or `max` that is text (the bounds of a date), go to the control only.
- `required` on `address.city` does not fire when the model has no `address` object. Put the
  object in the state.
- `required` accepts `false` for a checkbox. To make the user check it, use `"const": true` in
  `schema`.
- `compileJsonSchema` does not check `pattern`, references or combinators. When `schema` has a
  keyword that it does not check, `<Render>` gives `@onError` a `MarquetryError` with the code
  `component-error`. Its `issues` name each keyword. The form still renders.
- The server must validate the data again.

## State and submit

- The form edits a copy of the object that `model` binds to. The state does not change while
  the user types.
- A valid submit writes a copy to the state with `@update('model', …)`, then starts the
  actions of `submit`. An action reads the new data with `$state`.
- A submit with errors starts the actions of `invalid`.
- Reset makes a new copy from the state, then starts the actions of `reset`.
- When the state or a later spec changes the bound object, the copy follows it while the user
  has no edits. After the first edit, the form keeps the edits of the user until a submit or a
  reset.
- The `date-picker` control stores a `Date`, which is not JSON. Use `date` for a date as text.

## Tests

Use Formwright's `FormHarness` and `FieldHarness`
(`@ember-formwright/test-support`) and the field harnesses of
`@ember-joinery/formwright/test-support`. `Form` uses `name`, or the element id, as the name of
the Formwright form. This package adds one harness, at `@ember-marquetry/formwright/test-support`:

```ts
import { FormHarness } from '@ember-formwright/test-support'
import { InputFieldHarness } from '@ember-joinery/formwright/test-support'
import { FieldsetHarness } from '@ember-marquetry/formwright/test-support'

const form = new FormHarness('signup')
await form.field('email', InputFieldHarness).fillIn('ada@example.com')
await form.submit()
await new FieldsetHarness('account').read('legend').should.equal('Account')
```
