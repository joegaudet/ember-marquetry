# API reference

The build of the guide generates the API reference of each package from its type declarations. A
page lists each module and what the module exports. For each export, it shows the doc comment and
the arguments (a component) or the parameters (a function). For a class or an interface, it shows
the members. The other pages show the same things in use. Look up a type here.

| Package                                                       | What it holds                                                                                            |
| ------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| [`@ember-marquetry/core`](/reference/core.md)                 | The spec, the stream compiler, the expressions, the catalog, the prompt, the agent events and the thread |
| [`@ember-marquetry/ember`](/reference/ember.md)               | `<Render>`, the registry and `Generation`                                                                |
| [`@ember-marquetry/joinery`](/reference/joinery.md)           | The catalog and the registry of Joinery components, the layout parts, the page templates and the add-ons |
| [`@ember-marquetry/formwright`](/reference/formwright.md)     | The `Form`, `Field` and `Fieldset` elements, on Formwright                                               |
| [`@ember-marquetry/chat`](/reference/chat.md)                 | The chat thread                                                                                          |
| [`@ember-marquetry/markdown`](/reference/markdown.md)         | A markdown parser for streamed model text                                                                |
| [`@ember-marquetry/sse`](/reference/sse.md)                   | A fetch client for JSONL and Server-Sent Events, and the JSONL chat transport                            |
| [`@ember-marquetry/ai-sdk`](/reference/ai-sdk.md)             | The adapter for the Vercel AI SDK UI message stream                                                      |
| [`@ember-marquetry/ag-ui`](/reference/ag-ui.md)               | The adapter for AG-UI 1                                                                                  |
| [`@ember-marquetry/a2ui`](/reference/a2ui.md)                 | The converter from A2UI v0                                                                               |
| [`@ember-marquetry/mcp-apps`](/reference/mcp-apps.md)         | The host for MCP Apps                                                                                    |
| [`@ember-marquetry/inspector`](/reference/inspector.md)       | The dev panel                                                                                            |
| [`@ember-marquetry/test-support`](/reference/test-support.md) | The harnesses of `<Render>` and the scripted stream                                                      |

The tools have no browser API: see the [ESLint plugin](/tools/eslint-plugin.md), the
[skills](/tools/skills.md) and the [copy CLI](/tools/copy-cli.md).
