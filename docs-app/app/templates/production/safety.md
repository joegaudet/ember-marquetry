# Safety

A model writes the spec, so treat each spec as data from outside your app. Marquetry limits
what a spec can do in four ways.

## Only catalog components, and no HTML

- The renderer shows only catalog components and never inserts HTML from the model. Each
  string from the model is text.
- The code of `CodeBlock` and the cells of `Table` and `DataTable` are text too.
- The catalog refuses a component, a prop, an event or an action that it does not list.
- The renderer compiles no template at runtime.
- [Markdown](/interfaces/markdown.md) makes a tree with no HTML. Text that looks like HTML
  stays text.
- A style comes only from numbers and enums that a schema validated. The free grid accepts only
  its grammar.

## The URL allow-list

Each link (`href`) has one check, `isSafeUrl` of `@ember-marquetry/joinery`. It permits
`http:`, `https:`, `mailto:`, `tel:` and relative URLs. With `urls.hosts`, an absolute URL must
have a host from the list. `*.example.com` permits each subdomain.

The browser loads an image, a video or audio with no click. A `$template` can put the state in such
a URL. So a URL of any host could send what the user types to that host.

Each `src` prop has the check `isSafeMediaUrl`. The A2UI `url` of `Image`, `Video` and `AudioPlayer`
has it too. The check accepts a relative URL, or an `http:` or `https:` URL with a host of
`urls.mediaHosts`. Without `urls.mediaHosts`, such a URL must be relative. Repair removes an
optional media prop that fails, so an `Avatar` shows its initials.

```ts
import { createJoineryCatalog } from '@ember-marquetry/joinery'

export const catalog = createJoineryCatalog({ urls: { hosts: ['example.com', '*.example.com'] } })
```

In this example, the catalog permits `example.com` only. The second link has another host, and the
third has a script URL. Both are not valid, so each shows the fallback. `@onError` gets an error for
each.

<Example @name="safety-urls" @title="The URL allow-list" />

Give the chat the same checks for the links (`@isSafeUrl`) and the images (`@isSafeImageUrl`)
of its markdown. Without `@isSafeImageUrl`, a markdown image must have a relative URL.

```ts
import { isSafeMediaUrl, isSafeUrl } from '@ember-marquetry/joinery'

const check = (url: string) => isSafeUrl(url, { hosts: ['example.com', '*.example.com'] })
const imageCheck = (url: string) => isSafeMediaUrl(url, { mediaHosts: ['cdn.example.com'] })
```

## MCP Apps isolation

An MCP App is HTML from an MCP server. `@ember-marquetry/mcp-apps` puts it in a sandboxed
frame:

- The frame loads the sandbox proxy page from a second origin. `<McpApp>` refuses a proxy on
  the origin of the app.
- The proxy frame has `sandbox="allow-scripts allow-same-origin"`, because the host checks the
  origin of each message. The proxy makes the app frame with `sandbox="allow-scripts"` only, so
  the app has an opaque origin.
- The app gets a strict CSP. A doctype and the CSP meta go at offset 0 of the HTML of the app, with
  no parse. So leading text or a comment cannot move the meta after a script.
- The proxy page gets a `frame-src` with only the approved frame domains. So the app cannot load
  a page with no CSP in its own frame.
- `<McpApp>` gives the app a domain that it declares only when `approveDomain` approves it.
- A request that the app sends without a handler fails with `-32000`.
- A call from the app to a tool that needs the approval of the user fails with `-32000`.
- The app gets a permission only when `approvePermissions` approves it.

A test in a real browser (`pnpm test:browser`) proves these facts with two origins:

1. The app cannot read the page of the host.
2. A fetch that the app did not declare fails. It also fails when the HTML of the app starts with a
   no-break space. It fails too when the HTML starts with a comment that is not regular.
3. The app cannot go to a page on another origin in its own frame.
4. A message from a wrong origin does not arrive.
5. The host refuses a proxy on its own origin.

The guide can show the fifth fact live:

<Example @name="chat-mcp-app-refused" @title="A proxy on the same origin is refused" />

<div class="callout callout--warning">

**What the CSP does not stop.** The CSP stops a fetch, a script or an image from a domain that the
app did not declare. It also stops a navigation to a page that is not in `frameDomains`. The app can
still go to a page of an approved frame domain, with data in the URL. When the host adds
`allow-popups`, the app can also open a popup with data in the URL. Treat the data that you give an
app as data that the app can send out.

</div>

## Keep the model key on the server

<div class="callout callout--warning">

**Do not put a model API key in the browser.** A key in the code of a page is a key that each
visitor can read. Call the model from your server, as the [Node](/tools/server-node.md) and the
[Rails](/tools/server-rails.md) examples do. The demo of this site keeps a pasted key in memory
only. It sends the key only to the provider. Use the demo only with a key that you can revoke.

A visitor who has no key can sign in with OpenRouter. The demo uses the OAuth PKCE flow of
OpenRouter, with no server. The visitor's own OpenRouter account pays. The key lasts one day and
has a limit of $1, which the visitor can change. The demo keeps the key in memory only.
`sessionStorage` holds only the code verifier and the state, until OpenRouter sends the visitor
back.

</div>

## The server validates again

The client validates each element before it renders, so a bad patch cannot render a component
outside the catalog. Form data and action params come from the browser, so the server must
validate them again. Add authentication and a rate limit to the endpoint before you put it on
the internet.
