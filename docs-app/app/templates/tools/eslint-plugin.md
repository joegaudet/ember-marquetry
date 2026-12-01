# ESLint plugin

`@ember-marquetry/eslint-plugin` has ESLint rules for Marquetry catalogs.

```bash
pnpm add --save-dev @ember-marquetry/eslint-plugin
```

```js
// eslint.config.js
import marquetry from '@ember-marquetry/eslint-plugin'

export default [marquetry.configs.recommended]
```

| Rule                                | What it checks                                                               |
| ----------------------------------- | ---------------------------------------------------------------------------- |
| `marquetry/require-description`     | Each component and action has a description. The model reads it.             |
| `marquetry/strict-props`            | The props schema is strict (`z.strictObject`). The fix changes `z.object`.   |
| `marquetry/no-reserved-action-name` | No action name starts with `state.`.                                         |
| `marquetry/no-html-props`           | No prop named `html`, `innerHTML`, `outerHTML` or `dangerouslySetInnerHTML`. |

The rules read the first argument of `defineCatalog`. To check a function of your own that
takes a catalog definition, give its name:

```js
rules: {
  'marquetry/require-description': ['error', { functions: ['defineMyCatalog'] }],
}
```

A rule reports only what it can read in the file. A definition that is a variable, a spread or
a function call gets no report.

The plugin runs in Node, in ESLint, so this page has no live example. Its tests are in
`packages/eslint-plugin/tests`.
