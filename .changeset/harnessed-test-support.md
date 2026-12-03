---
'@ember-marquetry/test-support': major
---

The harnesses are now Harnessed harnesses: `Harness` extends `ComponentHarness` of
`@harnessed-ts/core`. The API stays the same.

**Breaking change.** `@testing-library/dom` is now a required peer dependency. Add it to your
dev dependencies. Your own harness subclasses now inherit the members of `ComponentHarness`
(such as `count()`, `map()` and `read()`). If a subclass has a member with one of these names,
rename it.

- With `@harnessed-ts/should/register` in the test setup, each harness method has a `should`.
- `read(key, ...args)` gives a getter or a method a `should`:
  `await spec.read('fallbacks').should.eql([])`.
- `RenderHarness` has `text(id)`, `texts(id)`, `isDisabled(id)` and `press(id)`.
- A harness also takes the env of Harnessed, so a Jig story can name it as its harness.
- `ConfirmHarness` has the host `alertdialog`, so `await confirm.should.be.absent()` works.
- A harness takes `HarnessInit`: `{ within }` or the env of Harnessed. With the env of a Jig
  story, the actions click and type as a user, and a child harness (the confirm dialog, a
  message, a tool call) gets the same env. A subclass uses `clickOn`, `fillInto` and `within`.
