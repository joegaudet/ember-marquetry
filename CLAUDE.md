# Marquetry

The plan and every decision behind it: [MARQUETRY_PLAN.md](MARQUETRY_PLAN.md). Change a
decision only with the maintainer's agreement, and record the change at the top of the plan.

## The gate

Run the gate; do not assume it. Use Node 24: prefix each command with
`volta run --node 24.11.1`.

- `pnpm build`
- `pnpm typecheck`
- `pnpm lint`
- `pnpm format:check`
- `pnpm test` (Vitest: the plain TypeScript packages and the examples)
- `pnpm test:ember` (the Ember packages, in `test-app`)

## Rules

- Write the test first, and see it fail.
- No test calls a model or the network. Use the scripted stream from
  `@ember-marquetry/test-support`, a fake client, or a file from `recordings/`.
- The renderer shows only catalog components. Never render HTML from a spec, and never
  compile a template at runtime.
- An adapter never drops a value silently. It reports what it did not convert.
- A package ships whole: its harness, its tests (each render test ends in an axe audit), its
  guide page with tested examples, and a changeset.
- Write all prose in ASD-STE100 Simplified Technical English.

## Wire formats

Do not write a wire format from memory. The adapters follow these sources:

- A2UI v0.9.1: https://a2ui.org/specification/v0.9-a2ui/
- AG-UI 1.0: https://docs.ag-ui.com/spec/1.0/
- AI SDK UI message stream: https://ai-sdk.dev/docs/ai-sdk-ui/stream-protocol
