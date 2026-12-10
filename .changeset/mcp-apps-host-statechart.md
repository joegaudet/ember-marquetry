---
'@ember-marquetry/mcp-apps': patch
---

The app host keeps its state in a Switchyard statechart (`HostMachine`). The state goes from
`waiting` to `loading` to `ready`, and from each of these to `closed`. The `state` getter and the
`AppHostState` type do not change. The package now depends on `@switchyard-ts/core` and
`@real-enums/core`.
