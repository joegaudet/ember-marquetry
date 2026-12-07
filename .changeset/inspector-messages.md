---
'@ember-marquetry/inspector': patch
---

The inspector gets each string that it shows from `translator:main`, as `@ember-marquetry/chat` does. The package exports `messages`: each string with its id, its English text and a note for translators. `InspectorHarness` gets `label` and `headers`.
