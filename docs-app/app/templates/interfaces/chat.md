# Chat

`@ember-marquetry/chat` is a chat thread on Joinery components. It shows the reply of an agent while
the reply streams. The reply can have markdown text, reasoning and user interfaces that the agent
builds (surfaces). It can also have tool calls with approvals, and MCP Apps.

```bash
pnpm add @ember-marquetry/chat @ember-joinery/ember @ember-joinery/code-block
```

```gts
import { Chat } from '@ember-marquetry/chat'
import { catalog, registry } from '@ember-marquetry/joinery'
import { jsonlTransport } from '@ember-marquetry/sse'

const transport = jsonlTransport('/api/generate')

<template>
  <Chat @transport={{transport}} @catalog={{catalog}} @registry={{registry}} />
</template>
```

## The three transports

A transport is a `ChatTransport` from `@ember-marquetry/core`: an object with
`send(thread, signal): AsyncIterable<AgentEvent>`.

| Transport                               | Endpoint                                      |
| --------------------------------------- | --------------------------------------------- |
| [`jsonlTransport`](/adapters/sse.md)    | A JSONL spec endpoint, as the example servers |
| [`aiSdkTransport`](/adapters/ai-sdk.md) | An AI SDK chat endpoint                       |
| [`agUiTransport`](/adapters/ag-ui.md)   | An AG-UI agent endpoint                       |

## Try it

This example has a transport of its own: each send plays the next recorded reply. In a test,
`scriptedTransport` from `@ember-marquetry/chat/test-support` does the same. Send a message: the reply has markdown and a table (a surface).
Send a second message: the agent calls `sendEmail`, and the call waits for your approval.

<Example @name="chat-scripted" @title="A scripted chat with a surface and an approval" />

## Arguments

| Argument          | What it does                                                               |
| ----------------- | -------------------------------------------------------------------------- |
| `@transport`      | Sends the thread to the agent, and gives the events of the reply.          |
| `@catalog`        | The catalog of the surfaces.                                               |
| `@registry`       | The components of the catalog.                                             |
| `@thread`         | A controlled thread. Give it with `@onThreadChange`.                       |
| `@onThreadChange` | Gets each new thread. Without `@thread`, the chat keeps the thread itself. |
| `@toolComponents` | Tool name to the component that shows a call of the tool.                  |
| `@mcpApps`        | The MCP Apps of the chat.                                                  |
| `@actions`        | Catalog action name to handler, for the surfaces.                          |
| `@isSafeUrl`      | The URL check for the links and images of the markdown.                    |
| `@isSafeImageUrl` | The URL check for the images of the markdown. Default: relative URLs only. |
| `@label`          | The label of the text field. Default: "Message".                           |

## Approvals and tool components

`DefaultTool` shows the name and the status of a call. For `approval-requested`, it shows an approve
button and a deny button. A tool component of your own gets `@part`, `@onApprove(reason?)`,
`@onDeny(reason?)` and `@onOutput(output)`.

An answer or an output starts the next run. The run starts only when no other tool of the last
message waits for the user. When the answer arrives while the reply still streams, the next run
starts when the reply ends. A stop of the reply cancels that run.

## MCP Apps

A tool whose `_meta.ui.resourceUri` is a `ui://` URI shows as an MCP App, in a sandboxed frame.
The host is `@ember-marquetry/mcp-apps`.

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

You need a second origin. Make the proxy page at build time with `createProxyPage` from
`@ember-marquetry/mcp-apps/proxy-page`. Serve it on that origin. `<McpApp>` refuses a proxy on the
origin of the app, and shows an error. This example gives it a proxy on the origin of this page:

<Example @name="chat-mcp-app-refused" @title="A proxy on the same origin is refused" />

The app gets a domain that it declares in its CSP only when `approveDomain` approves it. A call from
the app to a tool that needs the approval of the user fails. A call from the app has no approval
step.

[Safety](/production/safety.md#mcp-apps-isolation) lists what the isolation proves.

## Tests

`@ember-marquetry/chat/test-support` has `ChatHarness`, `MessageHarness`, `ToolPartHarness`,
`McpAppHarness` and `scriptedTransport`.

```ts
const chat = new ChatHarness()
await chat.send('Hi')
await chat.messages[1]!.read('text').should.equal('Hello')
```

`send` waits for the end of the run. While a stream stays open, do not wait for `send`. Use
`waitUntil(() => chat.isStreaming)`. Then call `chat.stop()`.

## Known limits

- The transcript does not anchor the turns of the user.
- The chat has no styles of its own. Markdown lists and quotes use the styles of your app.
- The chat does not use Joinery's `Attachment` and `Questionnaire` yet.
