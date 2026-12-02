/**
 * "Sign in with OpenRouter" for the demo: the OAuth PKCE flow of
 * https://openrouter.ai/docs/guides/overview/auth/oauth.md, with no server. The visitor's own
 * OpenRouter account pays. The key stays in the memory of the page: this module only returns it.
 */

export const OPENROUTER_API = 'https://openrouter.ai/api/v1'
export const AUTH_URL = 'https://openrouter.ai/auth'
export const AUTH_KEYS_URL = `${OPENROUTER_API}/auth/keys`
/** https://openrouter.ai/docs/api-reference/models/get-models.md: public, no key. */
export const MODELS_URL = `${OPENROUTER_API}/models`
/** The one `sessionStorage` item: the verifier and the state, never a key. */
export const SIGN_IN_ITEM = 'marquetry-demo-openrouter-sign-in'

/** The parts of the browser that the sign-in uses. Tests give a fake. */
export interface Browser {
  location: { origin: string; pathname: string; search: string; hash: string }
  storage: Pick<Storage, 'getItem' | 'setItem' | 'removeItem'>
  /** Changes the URL with no navigation: `history.replaceState`. */
  replaceState(url: string): void
  /** Goes to another page. */
  redirect(url: string): void
  fetch(url: string, init?: RequestInit): Promise<Response>
}

export const windowBrowser = (): Browser => ({
  location: window.location,
  storage: window.sessionStorage,
  replaceState: url => window.history.replaceState(window.history.state, '', url),
  redirect: url => window.location.assign(url),
  fetch: (url, init) => window.fetch(url, init),
})

function base64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '')
}

/** 32 random bytes in base64url. */
const randomToken = () => base64url(crypto.getRandomValues(new Uint8Array(32)))

/** The S256 challenge: base64url(SHA-256(verifier)), with no padding. */
export async function codeChallenge(verifier: string): Promise<string> {
  const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier))
  return base64url(new Uint8Array(hash))
}

/** The page of the demo: the origin and the path, with no query or hash. */
export const callbackURL = (location: Browser['location']) => location.origin + location.pathname

export function authorizeURL(options: { callback: string; challenge: string; state: string }) {
  const params = new URLSearchParams({
    callback_url: options.callback,
    code_challenge: options.challenge,
    code_challenge_method: 'S256',
    state: options.state,
    key_label: 'Marquetry demo',
    expiration: '1-day',
    limit: '1',
  })
  return `${AUTH_URL}?${params}`
}

/** Keeps a new verifier and state for the callback, and goes to OpenRouter. */
export async function startSignIn(browser: Browser): Promise<void> {
  const verifier = randomToken()
  const state = randomToken()
  browser.storage.setItem(SIGN_IN_ITEM, JSON.stringify({ verifier, state }))
  const challenge = await codeChallenge(verifier)
  browser.redirect(authorizeURL({ callback: callbackURL(browser.location), challenge, state }))
}

export type SignInResult = { key: string } | { error: string }

function readItem(value: string | null): { verifier: string; state: string } | undefined {
  if (!value) return undefined
  try {
    const item = JSON.parse(value) as { verifier?: unknown; state?: unknown }
    if (typeof item.verifier === 'string' && typeof item.state === 'string') {
      return { verifier: item.verifier, state: item.state }
    }
  } catch {
    // A bad item is the same as no item.
  }
  return undefined
}

function exchangeError(status: number, text: string): string {
  if (status === 400) {
    return 'OpenRouter refused the sign-in (HTTP 400: Invalid code_challenge_method). Sign in again.'
  }
  if (status === 403 && /expired/i.test(text)) {
    return 'The sign-in code expired (HTTP 403). A code lasts 10 minutes. Sign in again.'
  }
  if (status === 403) {
    return 'OpenRouter refused the code (HTTP 403: Invalid code or code_verifier). Make sure that you are signed in to OpenRouter, then sign in again.'
  }
  return `OpenRouter answered with HTTP ${status}. Sign in again.`
}

/**
 * Finishes a sign-in when the page loads. It returns `undefined` when no sign-in started.
 * It deletes the stored item and removes `code` and `state` from the URL before the request,
 * because the code works one time only.
 */
export async function finishSignIn(browser: Browser): Promise<SignInResult | undefined> {
  const params = new URLSearchParams(browser.location.search)
  const code = params.get('code')
  const returnedState = params.get('state')
  const stored = readItem(browser.storage.getItem(SIGN_IN_ITEM))
  if (!code && !stored) return undefined

  browser.storage.removeItem(SIGN_IN_ITEM)
  params.delete('code')
  params.delete('state')
  const rest = params.toString()
  browser.replaceState(browser.location.pathname + (rest ? `?${rest}` : '') + browser.location.hash)

  // OpenRouter sends no code and no state when the visitor denies the access.
  if (!code) return { error: 'You did not allow the access on OpenRouter, so the demo has no key.' }
  if (!stored || stored.state !== returnedState) {
    return {
      error:
        'The sign-in did not start on this page, so the demo did not use the code. Sign in again.',
    }
  }

  let response: Response
  try {
    response = await browser.fetch(AUTH_KEYS_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        code,
        code_verifier: stored.verifier,
        code_challenge_method: 'S256',
      }),
    })
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error)
    return { error: `The demo could not reach OpenRouter (${message}). Sign in again.` }
  }
  if (!response.ok) return { error: exchangeError(response.status, await response.text()) }
  const body = (await response.json().catch(() => undefined)) as { key?: unknown } | undefined
  if (typeof body?.key !== 'string' || body.key === '') {
    return { error: 'OpenRouter sent no key. Sign in again.' }
  }
  return { key: body.key }
}

/** The ids of the OpenRouter models, the free (`:free`) models first. Empty when it fails. */
export async function loadModels(browser: Pick<Browser, 'fetch'>): Promise<string[]> {
  try {
    const response = await browser.fetch(MODELS_URL)
    if (!response.ok) return []
    const body = (await response.json()) as { data?: unknown }
    if (!Array.isArray(body.data)) return []
    const ids = body.data
      .map(model => (model as { id?: unknown } | null)?.id)
      .filter((id): id is string => typeof id === 'string')
    const free = ids.filter(id => id.endsWith(':free'))
    return [...free, ...ids.filter(id => !id.endsWith(':free'))]
  } catch {
    return []
  }
}
