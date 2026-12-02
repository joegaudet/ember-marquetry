# Actions

An element starts actions from its events. Only the state actions and the actions of the
catalog run.

```json
{
  "type": "Button",
  "props": { "label": "Save" },
  "on": { "press": { "action": "saveList", "params": { "items": { "$state": "/items" } } } }
}
```

`on` takes one action or a list. The actions of an event run in order.

## State actions

Each catalog has the state actions. They change the state of the spec, with no code of the app.

| Action         | What it does                                   |
| -------------- | ---------------------------------------------- |
| `state.set`    | Sets the value at `path` to `value`.           |
| `state.toggle` | Changes the boolean at `path` to its opposite. |
| `state.push`   | Adds `value` to the end of the list at `path`. |
| `state.remove` | Removes the value at `path`.                   |

`path` is a JSON pointer, or a `$bind` or `$bindItem` expression.

## Catalog actions

A catalog action has a description for the model, and a schema for its params. The app gives the
handler to `<Render>` in `@actions`:

```ts
const catalog = defineCatalog({
  components: {},
  actions: {
    saveList: {
      description: 'Saves the shopping list.',
      params: z.strictObject({ items: z.array(z.string()) }),
      confirm: { title: 'Save the list?', description: 'The team sees the saved list.' },
    },
  },
})
```

For a catalog action, the params resolve and the schema validates them. An action with
`confirm` then shows a dialog. The handler runs last. Give Joinery's `Confirm` to `@Confirm`,
or use the built-in dialog.

## Try it

**Add milk** runs `state.push`, and **Remove the first item** runs `state.remove`. **Save**
runs the catalog action `saveList`: the dialog asks first. Cancel it, and the handler does not
run.

<Example @name="actions-demo" @title="State actions and a confirmed action" />

## What stops the list

These stop the rest of the actions of an event:

- params that are not valid,
- an action with no handler,
- a refused confirm,
- a handler that throws or rejects.

The check for the handler comes before the dialog, so the user does not confirm an action that
cannot run. `@onAction` runs after each action, with `{ action, params, elementId, event,
detail }` and `result` or `error`.
