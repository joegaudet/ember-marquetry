// The isolation of an MCP App, in a real browser with two origins. Run `pnpm build` first: the
// host page loads `dist/index.js`, and the proxy page has `dist/proxy.global.js`.
//
// The servers listen on the loopback interface only. Nothing goes to the network.
import { after, before, test } from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createServer } from 'node:http'
import { createRequire } from 'node:module'
import { dirname, relative } from 'node:path'
import { chromium } from 'playwright'
import { createProxyPage } from '../dist/proxy-page.js'

const dist = new URL('../dist/', import.meta.url)

// `dist/index.js` imports its dependencies by name. The host page gets them through an import
// map, and the server sends each file from the folder of its package.
const require = createRequire(import.meta.url)
const entries = {
  '@switchyard-ts/core': require.resolve('@switchyard-ts/core'),
  '@real-enums/core': require.resolve('@real-enums/core'),
}
entries['@sindresorhus/is'] = createRequire(entries['@switchyard-ts/core']).resolve(
  '@sindresorhus/is',
)
const depDirs = Object.values(entries).map(entry => dirname(entry))
const importMap = JSON.stringify({
  imports: Object.fromEntries(
    Object.entries(entries).map(([name, entry], i) => [
      name,
      `/deps/${i}/${relative(depDirs[i], entry)}`,
    ]),
  ),
})

/** What the app does. It reports each result to the host through the proxy, as a log. */
const APP = `<!doctype html><html><body><script>
const report = data =>
  parent.postMessage({ jsonrpc: '2.0', method: 'notifications/message', params: { level: 'info', data } }, '*')
const read = get => { try { return get() } catch (error) { return error.name } }
report({
  check: 'dom',
  origin: self.origin,
  parent: read(() => parent.document.body.innerHTML),
  top: read(() => top.document.body.innerHTML),
  topLocation: read(() => top.location.href),
})
const violations = []
addEventListener('securitypolicyviolation', event => violations.push(event.effectiveDirective))
fetch(SECRET_URL).then(
  () => report({ check: 'fetch', result: 'loaded' }),
  error => setTimeout(() => report({ check: 'fetch', result: error.name, violations }), 100),
)
// Through the proxy: the host gets it.
parent.postMessage({ jsonrpc: '2.0', id: 1, method: 'ui/open-link', params: { url: 'https://example.com/proxy' } }, '*')
// Straight to the host page, past the proxy: the origin is "null", so the host drops it.
top.postMessage({ jsonrpc: '2.0', id: 2, method: 'ui/open-link', params: { url: 'https://example.com/direct' } }, '*')
</script></body></html>`

/** The host page. `startApp` makes the bridge, then loads the proxy page in the frame. */
const HOST = `<!doctype html><html lang="en"><head><title>Host</title></head><body>
<p id="private">The private data of the host</p>
<iframe title="App" sandbox="allow-scripts allow-same-origin"></iframe>
<script type="importmap">IMPORT_MAP</script>
<script type="module">
import { createAppHost } from '/mcp-apps/index.js'
const frame = document.querySelector('iframe')
window.logs = []
window.links = []
window.startApp = (proxyUrl, html, proxyOrigin = new URL(proxyUrl).origin) => {
  try {
    const host = createAppHost({
      window,
      frame: frame.contentWindow,
      hostOrigin: location.origin,
      proxyOrigin,
      resource: { html },
      onLog: params => window.logs.push(params.data),
      onOpenLink: url => void window.links.push(url),
    })
    host.start()
    frame.src = proxyUrl
    return 'started'
  } catch (error) {
    return error.name + ':' + error.code
  }
}
window.ready = true
</script></body></html>`

/** A page on a third origin that sends a request to its parent. */
const STRANGER = `<!doctype html><html><body><script>
parent.postMessage({ jsonrpc: '2.0', id: 9, method: 'ui/open-link', params: { url: 'https://example.com/stranger' } }, '*')
</script></body></html>`

/** A page on the third origin. It reads the secret, and reports through its parent. */
const AWAY = `<!doctype html><html><body><script>
const report = data =>
  parent.postMessage({ jsonrpc: '2.0', method: 'notifications/message', params: { level: 'info', data } }, '*')
fetch(SECRET_URL).then(() => report({ check: 'away', result: 'loaded' }), error => report({ check: 'away', result: error.name }))
</script></body></html>`

let hostServer
let proxyServer
let browser
let hostOrigin
let thirdOrigin
let proxyUrl
let secretRequests = 0

function listen(server) {
  // No host: the server takes IPv4 and IPv6, so `127.0.0.1` and `localhost` both reach it.
  return new Promise(resolve => server.listen(0, () => resolve(server.address().port)))
}

before(async () => {
  hostServer = createServer(async (request, response) => {
    const path = new URL(request.url, 'http://host').pathname
    if (path === '/secret') {
      secretRequests++
      response.writeHead(200, { 'access-control-allow-origin': '*' }).end('secret')
    } else if (path === '/') {
      response
        .writeHead(200, { 'content-type': 'text/html' })
        .end(HOST.replace('IMPORT_MAP', importMap))
    } else if (path === '/away.html') {
      const away = AWAY.replace('SECRET_URL', JSON.stringify(`${hostOrigin}/secret`))
      response.writeHead(200, { 'content-type': 'text/html' }).end(away)
    } else if (path === '/stranger.html') {
      response.writeHead(200, { 'content-type': 'text/html' }).end(STRANGER)
    } else if (/^\/mcp-apps\/[\w-]+\.js$/.test(path)) {
      const file = await readFile(new URL(path.slice('/mcp-apps/'.length), dist))
      response.writeHead(200, { 'content-type': 'text/javascript' }).end(file)
    } else if (/^\/deps\/\d+\/[\w/.-]+\.js$/.test(path) && !path.includes('..')) {
      const [, , index, ...rest] = path.split('/')
      const file = await readFile(`${depDirs[Number(index)]}/${rest.join('/')}`)
      response.writeHead(200, { 'content-type': 'text/javascript' }).end(file)
    } else {
      response.writeHead(404).end()
    }
  })
  const hostPort = await listen(hostServer)
  hostOrigin = `http://127.0.0.1:${hostPort}`
  // Another name of the same server is another origin.
  thirdOrigin = `http://localhost:${hostPort}`

  const page = await createProxyPage({ hostOrigins: [hostOrigin] })
  proxyServer = createServer((_request, response) => {
    response.writeHead(200, { 'content-type': 'text/html' }).end(page)
  })
  proxyUrl = `http://127.0.0.1:${await listen(proxyServer)}/sandbox.html`
  // CI has Chrome, as for the Ember tests, so it downloads no browser.
  browser = await chromium.launch(process.env.CI ? { channel: 'chrome' } : {})
})

after(async () => {
  await browser?.close()
  hostServer?.close()
  proxyServer?.close()
})

/** Opens the host page on `origin`. */
async function openHost(origin = hostOrigin) {
  const page = await browser.newPage()
  await page.goto(`${origin}/`)
  await page.waitForFunction(() => window.ready === true)
  return page
}

const app = () => APP.replace('SECRET_URL', JSON.stringify(`${hostOrigin}/secret`))

/** The frame of the proxy page, and the app frame in it. */
function frames(page) {
  const proxy = page.frames().find(frame => frame.url() === proxyUrl)
  return { proxy, app: proxy?.childFrames()[0] }
}

async function logOf(page, check) {
  const handle = await page.waitForFunction(
    name => window.logs.find(log => log.check === name),
    check,
  )
  return handle.jsonValue()
}

test('the app runs in an opaque origin and cannot read the DOM of the host', async () => {
  const page = await openHost()
  assert.equal(
    await page.evaluate(([url, html]) => window.startApp(url, html), [proxyUrl, app()]),
    'started',
  )

  const dom = await logOf(page, 'dom')
  assert.equal(dom.origin, 'null')
  assert.equal(dom.parent, 'SecurityError', 'the app cannot read the proxy page')
  assert.equal(dom.top, 'SecurityError', 'the app cannot read the host page')
  assert.equal(dom.topLocation, 'SecurityError')

  const { app: appFrame } = frames(page)
  assert.ok(appFrame, 'the proxy made the app frame')
  const sandbox = await frames(page).proxy.evaluate(() =>
    document.querySelector('iframe').getAttribute('sandbox'),
  )
  assert.equal(sandbox, 'allow-scripts', 'the app frame has no allow-same-origin')
  await page.close()
})

test('the CSP stops a fetch to a domain that the app did not declare', async () => {
  const page = await openHost()
  const before = secretRequests
  await page.evaluate(([url, html]) => window.startApp(url, html), [proxyUrl, app()])

  const fetched = await logOf(page, 'fetch')
  assert.equal(fetched.result, 'TypeError')
  assert.deepEqual(fetched.violations, ['connect-src'])
  assert.equal(secretRequests, before, 'the request did not leave the browser')
  await page.close()
})

// Each input starts with text that a regular expression and the HTML parser read differently.
// The meta must still come first, so the CSP applies to the script.
for (const [name, start, end] of [
  ['a no-break space', '\u00a0', ''],
  ['an abrupt comment "<!-->"', '<!-->', '--><p>app</p>'],
  ['an abrupt comment "<!--->"', '<!--->', '--><p>app</p>'],
  ['a comment that ends with "--!>"', '<!-- x --!>', ' --><!doctype html><p>app</p>'],
]) {
  test(`the CSP applies when the app starts with ${name}`, async () => {
    const page = await openHost()
    const before = secretRequests
    const html = `${start}<script>
const report = data =>
  parent.postMessage({ jsonrpc: '2.0', method: 'notifications/message', params: { level: 'info', data } }, '*')
fetch(${JSON.stringify(`${hostOrigin}/secret`)}).then(
  () => report({ check: 'fetch', result: 'loaded' }),
  error => report({ check: 'fetch', result: error.name }),
)
</script>${end}`
    await page.evaluate(([url, app]) => window.startApp(url, app), [proxyUrl, html])
    const fetched = await logOf(page, 'fetch')
    assert.equal(fetched.result, 'TypeError')
    assert.equal(secretRequests, before, 'the request did not leave the browser')
    await page.close()
  })
}

test('the app frame cannot go to a page that has no CSP', async () => {
  const page = await openHost()
  const before = secretRequests
  const html = `<!doctype html><script>
parent.postMessage({ jsonrpc: '2.0', method: 'notifications/message', params: { level: 'info', data: { check: 'started' } } }, '*')
location.href = ${JSON.stringify(`${thirdOrigin}/away.html`)}
</script>`
  await page.evaluate(([url, app]) => window.startApp(url, app), [proxyUrl, html])
  await logOf(page, 'started')
  await page.waitForTimeout(1000)
  assert.deepEqual(
    await page.evaluate(() => window.logs.filter(log => log.check === 'away')),
    [],
    'the page on the other origin did not reach the host',
  )
  assert.equal(secretRequests, before, 'the page on the other origin did not load')
  await page.close()
})

test('the host takes a request only from the proxy frame on the proxy origin', async () => {
  const page = await openHost()
  await page.evaluate(([url, html]) => window.startApp(url, html), [proxyUrl, app()])
  await page.waitForFunction(() => window.links.length > 0)
  await logOf(page, 'fetch')
  assert.deepEqual(await page.evaluate(() => window.links), ['https://example.com/proxy'])

  // The proxy frame goes to a page on a third origin. Its window is the same, so only the check
  // of the origin can drop the request of the new page.
  const stranger = `${thirdOrigin}/stranger.html`
  const navigated = page.waitForEvent('framenavigated', frame => frame.url() === stranger)
  await page.evaluate(url => {
    document.querySelector('iframe').src = url
  }, stranger)
  const frame = await navigated
  await frame.waitForLoadState('load')
  await page.waitForTimeout(300)
  assert.deepEqual(await page.evaluate(() => window.links), ['https://example.com/proxy'])
  await page.close()
})

/** Loads the proxy page with no host bridge, and sends it the resource from the host page. */
async function sendResourceFrom(origin) {
  const page = await openHost(origin)
  const navigated = page.waitForEvent('framenavigated', frame => frame.url() === proxyUrl)
  await page.evaluate(url => {
    document.querySelector('iframe').src = url
  }, proxyUrl)
  await (await navigated).waitForLoadState('load')
  await page.evaluate(() =>
    document.querySelector('iframe').contentWindow.postMessage(
      {
        jsonrpc: '2.0',
        method: 'ui/notifications/sandbox-resource-ready',
        params: { html: '<p>An app</p>' },
      },
      '*',
    ),
  )
  await page.waitForTimeout(300)
  const count = frames(page).proxy.childFrames().length
  await page.close()
  return count
}

test('the proxy drops a message from a host origin that it does not know', async () => {
  assert.equal(await sendResourceFrom(hostOrigin), 1, 'from a known origin, the app frame shows')
  assert.equal(await sendResourceFrom(thirdOrigin), 0, 'from another origin, nothing shows')
})

test('the host refuses a proxy on its own origin', async () => {
  const page = await openHost()
  const result = await page.evaluate(
    ([url, html]) => window.startApp(url, html),
    [`${hostOrigin}/sandbox.html`, app()],
  )
  assert.equal(result, 'McpAppsError:same-origin')
  await page.close()
})
