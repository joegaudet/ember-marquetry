---
'@ember-marquetry/test-support': minor
---

The harnesses are now Harnessed harnesses: `Harness` extends `ComponentHarness` of
`@harnessed-ts/core`. The API stays the same. Add `@testing-library/dom` to your dev
dependencies.

- With `@harnessed-ts/should/register` in the test setup, each harness method has a `should`.
- `read(key, ...args)` gives a getter or a method a `should`:
  `await spec.read('fallbacks').should.eql([])`.
- `RenderHarness` has `text(id)`, `texts(id)` and `isDisabled(id)`.
- A harness also takes the env of Harnessed, so a Jig story can name it as its harness.
- `ConfirmHarness` has the host `alertdialog`, so `await confirm.should.be.absent()` works.
