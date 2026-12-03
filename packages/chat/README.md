# @ember-marquetry/chat

A chat thread for [Marquetry](https://joegaudet.com/ember-marquetry/), on Joinery components.
It shows the reply of an agent while it streams: markdown text, reasoning, user interfaces
that the agent builds (surfaces), tool calls with approvals, and MCP Apps.

```bash
pnpm add @ember-marquetry/chat @ember-joinery/ember @ember-joinery/code-block
```

## Use the chat

```gts
import { Chat } from '@ember-marquetry/chat'
import { catalog, registry } from '@ember-marquetry/joinery'
import { jsonlTransport } from '@ember-marquetry/sse'

const transport = jsonlTransport('/api/generate')

<template>
  <Chat @transport={{transport}} @catalog={{catalog}} @registry={{registry}} />
</template>
```

The chat has a text field with a label, a send button, and a stop button while a reply
streams. The stop button aborts the signal that the transport gets. The chat shows the error of
the thread in an alert.

A transport is a `ChatTransport` from `@ember-marquetry/core`. Use `jsonlTransport`
(`@ember-marquetry/sse`), `aiSdkTransport` (`@ember-marquetry/ai-sdk`) or `agUiTransport`
(`@ember-marquetry/ag-ui`), or write one: an object with
`send(thread, signal): AsyncIterable<AgentEvent>`.

## Arguments

| Argument          | What it does                                                               |
| ----------------- | -------------------------------------------------------------------------- |
| `@transport`      | Sends the thread to the agent, and gives the events of the reply.          |
| `@catalog`        | The catalog of the surfaces.                                               |
| `@registry`       | The components of the catalog.                                             |
| `@thread`         | A controlled thread. Give it with `@onThreadChange`.                       |
| `@onThreadChange` | Gets each new thread. Without `@thread`, the chat keeps the thread itself. |
| `@toolComponents` | Tool name to the component that shows a call of the tool.                  |
| `@mcpApps`        | The MCP Apps of the chat. See "MCP Apps".                                  |
| `@actions`        | Catalog action name to handler, for the surfaces.                          |
| `@isSafeUrl`      | The URL check for the links and images of the markdown.                    |
| `@isSafeImageUrl` | The URL check for the images of the markdown. Default: relative URLs only. |
| `@label`          | The label of the text field. Default: "Message".                           |

To keep a thread in storage, give `@thread` and `@onThreadChange`:

```gts
<Chat
  @transport={{transport}}
  @catalog={{catalog}}
  @registry={{registry}}
  @thread={{this.thread}}
  @onThreadChange={{this.save}}
/>
```

## Parts

Each part of a message has its component. You can use each component alone.

- **Text:** the text of the user shows as it is. The text of the agent shows as markdown, with
  `<Markdown>`.
- **Reasoning:** a closed Joinery trace row. The user opens it to read the reasoning.
- **Surface:** `<Render>` from `@ember-marquetry/ember`. Its state is controlled. A change of the
  user goes into the thread with `setSurfaceState`, so the next message sends it to the agent.
- **Tool:** the component of `@toolComponents` for the tool, or `DefaultTool`. `DefaultTool`
  shows the name and the status of the call. For `approval-requested`, it shows an approve
  button and a deny button.
- **Data:** nothing. A `stream-error` part shows a small notice, for example
  "Line 3: The line is not JSON".

## Tool components and approvals

A tool component gets these arguments:

- `@part`: the tool part, with `toolName`, `status`, `input`, `output` and `error`.
- `@onApprove(reason?)` and `@onDeny(reason?)`: the answer to an approval request.
- `@onOutput(output)`: the output of a tool that the app runs.

```gts
import { fn } from '@ember/helper'
import { on } from '@ember/modifier'
import type { TOC } from '@ember/component/template-only'
import type { ToolComponentSignature } from '@ember-marquetry/chat'

const PickCity: TOC<ToolComponentSignature> = <template>
  <button type="button" {{on "click" (fn @onOutput "Paris")}}>Paris</button>
</template>

const toolComponents = { pickCity: PickCity }

<template>
  <Chat @toolComponents={{toolComponents}} … />
</template>
```

An answer or an output starts the next run, but only when no other tool of the last message
waits for the user. When the answer arrives while the reply still streams, the next run starts
when the reply ends. A stop of the reply cancels that run.

## Markdown

`<Markdown @text={{text}} />` renders markdown with Ember components: Joinery `Table` for tables,
and Joinery `CodeBlock` for code. The parser makes no HTML, so text that looks like HTML stays
text. While the text streams, only the last block parses again, and the blocks before it keep
their elements.

A link or an image shows only when its URL passes the check. The default check accepts `http:`,
`https:`, `mailto:`, `tel:` and relative URLs. An image must also pass `@isSafeImageUrl`. Its
default accepts only relative URLs, because the browser loads an image with no click, and the URL
can send data to its host. An image has `referrerpolicy="no-referrer"`. To permit only some hosts,
give the check of the catalog:

```ts
import { isSafeMediaUrl, isSafeUrl } from '@ember-marquetry/joinery'

const check = (url: string) => isSafeUrl(url, { hosts: ['example.com', '*.example.com'] })
const imageCheck = (url: string) => isSafeMediaUrl(url, { mediaHosts: ['cdn.example.com'] })
```

## MCP Apps

A tool whose `_meta.ui.resourceUri` is a `ui://` URI shows as an MCP App:

```ts
const mcpApps: McpAppsConfig = {
  tools, // the tools of the MCP server, with their _meta
  proxyUrl: 'https://apps.example.com/sandbox.html',
  loadResource: async uri => {
    const { contents } = await client.readResource({ uri })
    return { html: contents[0].text, csp: contents[0]._meta?.ui?.csp }
  },
  // Without this function, the app gets no domain that it declares.
  approveDomain: source => source === 'https://api.example.com',
  onOpenLink: url => void window.open(url, '_blank', 'noopener,noreferrer'),
}
```

You can also use `<McpApp>` alone. It gets `@part`, `@tool`, `@proxyUrl`, `@loadResource`, and
the handlers of `createAppHost` (`@onOpenLink`, `@onMessage`, `@onUpdateModelContext`,
`@onCallTool`, `@onReadResource`, `@approvePermissions`, `@approveDomain`, `@serverTools`), and
`@needsApproval`.

The safety comes from `@ember-marquetry/mcp-apps`:

- The frame loads the sandbox proxy page from `@proxyUrl`. The proxy must be on a second origin.
  `<McpApp>` refuses a proxy on the origin of the app, and shows an error.
- The proxy frame has `sandbox="allow-scripts allow-same-origin"`. It must keep its own origin,
  because the host checks the origin of each message. The proxy makes the app frame with
  `sandbox="allow-scripts"` only, so the app has an opaque origin.
- The app gets a strict CSP. A request that the app sends without a handler fails.
- The app gets a domain that it declares in its CSP only when `approveDomain` approves it. Without
  `approveDomain`, the host refuses each domain.
- A call from the app has no approval step. So the app cannot call a tool that needs the
  approval of the user: the host refuses the call with `-32000`. In a chat, a tool needs approval
  when a call of the tool in the thread had an approval request. Alone, `<McpApp>` refuses the
  tool of `@part` when the part has an `approvalId`, and each tool for which `@needsApproval`
  returns true. Do not put a tool that needs approval in `serverTools` unless `onCallTool` does
  its own check.
- The host sends the tool input when the call has it, and then the result, the error or the
  denial.

Read "What the CSP does not stop" in the README of `@ember-marquetry/mcp-apps`. Treat the data
that you give an app as data that the app can send out.

A test in a real browser (`pnpm test:browser`) proves these facts with two origins: the app
cannot read the page of the host, a fetch that the app did not declare fails, a message from a
wrong origin does not arrive, and a proxy on the origin of the host is refused.

## Tests

The harnesses are in `@ember-marquetry/chat/test-support`:

```ts
import { ChatHarness, scriptedTransport } from '@ember-marquetry/chat/test-support'

const transport = scriptedTransport([
  [{ type: 'run-start' }, { type: 'text', messageId: 'm', delta: 'Hello' }, { type: 'finish' }],
])
// render <Chat @transport={{transport}} … />
const chat = new ChatHarness()
await chat.send('Hi')
await chat.messages[1]!.read('text').should.equal('Hello')
```

- `ChatHarness`: the text field, `send`, `stop`, `isStreaming`, `error`, `messages`, `notices`
  and `tool(id)`.
- `MessageHarness`: `role`, `status`, `text` and `parts` of one message.
- `ToolPartHarness`: `status`, `text`, `approve()` and `deny()` of one tool call.
- `McpAppHarness`: the frame and the error of one MCP App.
- `scriptedTransport(replies)`: each `send` plays the next reply. After the last reply, a run
  waits for `push`, `end` and `fail`.

`send` waits for the end of the run. While a stream stays open, do not wait for `send`. Use
`waitUntil(() => chat.isStreaming)`, then `chat.stop()`.

## Known limits

- The transcript does not anchor the turns of the user (`@scrollAnchor` of Joinery's
  `MessageScroller`). With two anchors in a frame of no height, the scroller stops the page
  when it is removed.
- The chat has no styles of its own. Markdown lists and quotes use the styles of your app.
- The chat does not use Joinery's `Attachment` and `Questionnaire` yet.
