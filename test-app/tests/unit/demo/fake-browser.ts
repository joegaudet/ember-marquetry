import type { Browser } from 'test-app/demo/openrouter'

/** A request that the fake `fetch` got. */
export interface FetchCall {
  url: string
  method: string
  headers: Record<string, string>
  body: unknown
}

/** What the fake `fetch` answers for a URL: a response, or an error that it throws. */
export type FetchScript = (call: FetchCall) => Response | Error

/** A JSON response, as a server sends it. */
export const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

/**
 * The browser of the playground for tests: no network, no real URL and no real storage. It
 * records each redirect, each change of the URL and each request.
 */
export class FakeBrowser implements Browser {
  location: Browser['location']
  redirects: string[] = []
  urls: string[] = []
  calls: FetchCall[] = []
  readonly items = new Map<string, string>()

  constructor(
    readonly scripts: Record<string, FetchScript> = {},
    url = 'https://demo.test/ember-marquetry/demo/?ref=nav#/',
  ) {
    const { origin, pathname, search, hash } = new URL(url)
    this.location = { origin, pathname, search, hash }
  }

  storage: Browser['storage'] = {
    getItem: key => this.items.get(key) ?? null,
    setItem: (key, value) => void this.items.set(key, value),
    removeItem: key => void this.items.delete(key),
  }

  replaceState: Browser['replaceState'] = url => {
    this.urls.push(url)
    const next = new URL(url, this.location.origin)
    this.location = { ...this.location, search: next.search, hash: next.hash }
  }

  redirect: Browser['redirect'] = url => {
    this.redirects.push(url)
  }

  fetch: Browser['fetch'] = async (input, init) => {
    const url = String(input)
    const headers = Object.fromEntries(new Headers(init?.headers).entries())
    const body = typeof init?.body === 'string' ? (JSON.parse(init.body) as unknown) : undefined
    const call = { url, method: init?.method ?? 'GET', headers, body }
    this.calls.push(call)
    const script = this.scripts[url]
    const answer = script ? script(call) : new Error(`No script for ${url}`)
    if (answer instanceof Error) throw answer
    return answer
  }

  /** The current URL, and each value in the storage. */
  get text(): string {
    const { origin, pathname, search, hash } = this.location
    return [origin + pathname + search + hash, ...this.urls, ...this.items.values()].join('\n')
  }
}
