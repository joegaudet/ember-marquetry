# Introduction

Marquetry is generative UI for Ember. A model writes a user interface from Joinery components
and Formwright forms, and your app shows it while the model writes.

## How it works

1. **The catalog** is the list of what a model can render and do. Each component has a
   schema for its props. Each action has a schema for its params.
2. **The model** gets the prompt of the catalog. It writes JSON Lines, and each line is one
   [RFC 6902](https://www.rfc-editor.org/rfc/rfc6902) patch operation on a spec.
3. **The renderer**, `<Render>`, applies each patch while the stream is open. It validates each
   element against the catalog, and it shows the element with the Glimmer component of the
   registry.

The model never sends code or HTML. A spec is data: a flat map of elements, the id of the root,
and the state. An element can only be a component of the catalog, and an event can only start
an action of the catalog.

## A first render

This example plays a recorded model stream. Push **Play the recording**: the card, the fields
and the button arrive one patch at a time. Fill in the form and accept the terms. The button
starts the `createAccount` action of the app.

<Example @name="getting-started-first-render" @title="A form from a recorded stream" />

The recording is `recordings/signup.json` in the repository. Each chunk of text has its time
from the start of the request. `replayChunks` from `@ember-marquetry/core` plays the chunks
again, and `Generation` from `@ember-marquetry/ember` compiles them into a spec. No example in
this guide calls a model or the network.

## The packages

| Package                                                       | What it does                                                      |
| ------------------------------------------------------------- | ----------------------------------------------------------------- |
| [`@ember-marquetry/core`](/reference/core.md)                 | The spec, the stream compiler, the expressions, the catalog       |
| [`@ember-marquetry/ember`](/reference/ember.md)               | `<Render>`, the registry and `Generation`                         |
| [`@ember-marquetry/joinery`](/reference/joinery.md)           | The catalog and the registry of Joinery components                |
| [`@ember-marquetry/formwright`](/reference/formwright.md)     | `Form`, `Field` and `Fieldset` on Formwright                      |
| [`@ember-marquetry/chat`](/reference/chat.md)                 | A chat thread with surfaces, tool calls, approvals and MCP Apps   |
| [`@ember-marquetry/markdown`](/reference/markdown.md)         | A markdown parser for streamed text, with no HTML                 |
| [`@ember-marquetry/sse`](/reference/sse.md)                   | A fetch client for JSONL and Server-Sent Events                   |
| [`@ember-marquetry/ai-sdk`](/reference/ai-sdk.md)             | The adapter for the Vercel AI SDK UI message stream               |
| [`@ember-marquetry/ag-ui`](/reference/ag-ui.md)               | The adapter for AG-UI event streams                               |
| [`@ember-marquetry/a2ui`](/reference/a2ui.md)                 | The converter from A2UI v0.9.1 messages                           |
| [`@ember-marquetry/mcp-apps`](/reference/mcp-apps.md)         | A sandboxed host for MCP Apps                                     |
| [`@ember-marquetry/inspector`](/reference/inspector.md)       | A dev panel for the spec, the patches, the state and the problems |
| [`@ember-marquetry/test-support`](/reference/test-support.md) | The harnesses and the scripted stream                             |

The tools are on their own pages: the
[ESLint plugin](/tools/eslint-plugin.md), the [skills](/tools/skills.md) for code agents, and
the [copy CLI](/tools/copy-cli.md).
