# @ember-marquetry/mcp-apps

A host for [MCP Apps](https://modelcontextprotocol.io/extensions/apps/overview)
(`io.modelcontextprotocol/ui`, spec 2026-01-26): the sandbox proxy, the CSP, and the JSON-RPC
bridge to the app frame. The chat package of
[Marquetry](https://joegaudet.com/ember-marquetry/) uses it to show a tool result as an app.

```bash
pnpm add @ember-marquetry/mcp-apps
```

## You need a second origin

The spec puts the app in a frame on an origin that is not the origin of your app. Without a
second origin, the sandbox does not isolate the app, so `createAppHost` refuses to start.

1. Make the proxy page at build time:

   ```js
   import { writeFile } from 'node:fs/promises'
   import { createProxyPage } from '@ember-marquetry/mcp-apps/proxy-page'

   await writeFile(
     'sandbox/sandbox.html',
     await createProxyPage({ hostOrigins: ['https://app.example.com'] }),
   )
   ```

2. Serve `sandbox.html` on the second origin, for example
   `https://apps.example.com/sandbox.html`. A static host is enough. The page needs no server
   code and no special headers.

## Use the bridge

```ts
import { createAppHost } from '@ember-marquetry/mcp-apps'

const host = createAppHost({
  window,
  frame: iframe.contentWindow!, // the iframe that loads sandbox.html
  hostOrigin: location.origin,
  proxyOrigin: 'https://apps.example.com',
  resource: { html, meta }, // from resources/read: the text and _meta.ui
  tool, // the tool that the app shows
  serverTools, // the tools of the same server
  onOpenLink: url => window.open(url, '_blank', 'noopener,noreferrer'),
  onSizeChange: ({ height }) => (iframe.style.height = `${height}px`),
})
host.start()
host.sendToolInput(args)
host.sendToolResult(await callTool(args))
// before you remove the iframe:
await host.teardown('closed')
```

The host sends only the resource before the app says `ui/notifications/initialized`. Then it
sends the tool input one time, and the tool result or the cancel.

## Safety

- **Origins.** The host accepts a message only from the proxy frame and the proxy origin, and
  posts only to the proxy origin. The proxy accepts a message from the host only when the
  origin is in `hostOrigins`.
- **The app frame.** The proxy makes the app frame with `sandbox="allow-scripts"`, and never
  with `allow-same-origin`. The app has an opaque origin, so it cannot script the proxy page.
  An app that needs storage or cookies does not work. This is stricter than the reference
  host of the spec, on purpose.
- **CSP.** The policy is the restrictive default of the spec, with `object-src`, `frame-src`
  and `form-action` closed. A declared domain must be a scheme, a host and an optional port.
  The host removes and reports any other value. The proxy puts a doctype and a `<meta>` with
  the policy at offset 0 of the HTML of the app. It does not parse the HTML, so leading text or
  a comment cannot move the meta after a script.
- **Navigation.** The proxy page gets a `frame-src` with only the approved `frameDomains`
  (`'none'` when there are none), before it makes the app frame. The app frame inherits it. So
  the app cannot load a page with no CSP in its own frame. When the app frame loads a second
  document, the proxy stops the bridge. This last check is best effort: a script of the new
  document can post before its load event. The `frame-src` is the real control.
- **Deny by default.** `ui/open-link`, `ui/message`, `ui/update-model-context`, `tools/call`
  and `resources/read` fail with `-32000` unless you give a handler. `ui/open-link` opens only
  `http` and `https` URLs. `tools/call` runs only a tool of `serverTools` whose visibility has
  `"app"`. A size change is clamped to `containerDimensions`.
- **Permissions.** The app gets a permission (camera, microphone, geolocation, clipboard) only
  when `approvePermissions` approves it.
- **Domains.** `approveDomain` approves each CSP domain. `createAppHost` approves each valid
  domain when you do not give it. `<McpApp>` of `@ember-marquetry/chat` refuses each domain when
  you do not give it.
- **Tool calls.** A `tools/call` from the app has no approval step. Do not put a tool that needs
  the approval of the user in `serverTools`, unless `onCallTool` does its own check.
  `<McpApp>` refuses such a call.
- **What the CSP does not stop.** The CSP stops a fetch, a script or an image from a domain that
  the app did not declare, and a navigation of the app frame to a page that is not in
  `frameDomains`. It does not stop these:
  - The app can go to a page of an approved frame domain, with data in the URL. That page has no
    CSP of its own.
  - When the host adds `allow-popups`, the app can open a popup with data in the URL.
  - A hash-based `script-src` on the proxy page does not work: the app frame inherits it, and it
    stops the inline scripts of the app.

  Treat the data that you give an app as data that the app can send out.

- **Issues.** `host.issues` lists what the host refused or does not support, for example a
  domain that is not valid, a permission that you did not approve, or `_meta.ui.domain`.

## Tool helpers

- `uiResourceUri(tool)`: the `ui://` resource of a tool. It reports the deprecated key.
- `toolVisibility(tool)`: `["model", "app"]` by default.
- `modelTools(tools)`: the tools to give the model.

## Not supported

- `_meta.ui.domain`: one proxy origin serves each app.
- The draft spec (`ui/download-file`, `sampling/createMessage`, app-provided tools).
