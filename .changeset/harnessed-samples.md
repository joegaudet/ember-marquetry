---
'@ember-marquetry/chat': minor
'@ember-marquetry/inspector': patch
'@ember-marquetry/joinery': patch
'@ember-marquetry/formwright': patch
'@ember-marquetry/skills': patch
---

The harnesses of these packages extend the Harnessed `Harness` of
`@ember-marquetry/test-support`, so each one has `read()` and a `should` on each method. The
chat test support has a new `MarkdownHarness`: `headings()`, `bold()`, `tables()`,
`scripts()`, `links()` and `text()`. The READMEs, the guide and the skill show tests with
`should` assertions.
