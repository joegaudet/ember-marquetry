# Expressions

A prop value is a literal or an expression. Expressions are data: Marquetry reads the state
and never runs code from the model.

| Expression                               | What it does                                    |
| ---------------------------------------- | ----------------------------------------------- |
| `{ "$state": "/path" }`                  | Reads the state at a JSON pointer.              |
| `{ "$bind": "/path" }`                   | Reads the state, and a control writes it.       |
| `{ "$item": "/field" }`                  | Reads the current item of a `repeat`.           |
| `{ "$bindItem": "/field" }`              | Binds a control to a field of the current item. |
| `{ "$index": true }`                     | The index of the current item, from 0.          |
| `{ "$cond": c, "$then": a, "$else": b }` | Selects a value.                                |
| `{ "$template": "Hello ${/user/name}" }` | Fills a text. `\${` writes a literal `${`.      |

In a `$template`, `${/path}` reads the state, `${$item/field}` reads the current item and
`${$index}` is the index.

## Try it

Type a name: `$bind` writes the state, and `$template` reads it. The list is a `repeat`: each
checkbox reads its label with `$item` and binds to the `done` field of its item with
`$bindItem`. A template reads the index with `${$index}`. When both tasks are done, the
`$cond` of the badge selects the other text. The JSON below shows the state.

<Example @name="expressions-demo" @title="Bind, template, condition and repeat" />

## Conditions

A condition is a value, or one of `eq`, `neq`, `gt`, `gte`, `lt`, `lte`, `and`, `or` and
`not`:

```json
{ "and": [{ "$state": "/tasks/0/done" }, { "gt": [{ "$state": "/count" }, 2] }] }
```

An element with `visible` shows only while its condition is true.

## Repeat

An element with `repeat: { "each": "/path" }` renders its children one time for each item of
the list at that path.

## Safety

- A pointer never reads or writes `__proto__`, `constructor` or `prototype`.
- The props resolve against the state, then the catalog validates them. An element that stays
  not valid shows the fallback.
