---
'@ember-marquetry/ember': patch
'@ember-marquetry/test-support': patch
---

Accept Switchyard 0.8 and Harnessed 0.11. An app on these versions now gets one copy of each.

- `@ember-marquetry/ember` accepts `@switchyard-ts/core` and `@switchyard-ts/ember` at `>=0.5.0 <0.9.0`.
- `@ember-marquetry/test-support` accepts `@harnessed-ts/core` and `@harnessed-ts/ember` at `^0.10.0 || ^0.11.0`.

The ranges keep the old versions, so an app on Switchyard 0.5 or Harnessed 0.10 continues to work. The gate passes with Switchyard 0.8.0 and Harnessed 0.11.0, with no change to the code. The maintainer can change the ranges to accept only the new versions.
