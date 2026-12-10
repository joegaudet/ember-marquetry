---
title: Marquetry/Introduction
order: 0
---

# Marquetry stories

Each component that you render with Marquetry has a story here. Select a story in the sidebar,
then change its controls.

- **Render**: `<Render>` with a spec. The controls show a skeleton, a fallback and an action that
  asks first.
- **Catalog**: one story for each group of the catalog. The Component control selects the
  component, and `<Render>` shows its example spec from the guide.
- **Chat**: `<Chat>` with a recorded agent, and `<Markdown>`.
- **Tools**: the inspector.

No story calls a model or the network. The chat plays recorded replies.

Each story names a harness from a Marquetry test-support package, and its play function drives
the harness and asserts with `should`. The test suite runs each story as a test.

The [guide](https://ember-workbench.dev/marquetry/guide/) shows how to install and use each
package, and the [demo](https://ember-workbench.dev/marquetry/demo/) renders specs from a model.
