import { module, test } from 'qunit'
import {
  AUTH_KEYS_URL,
  MODELS_URL,
  SIGN_IN_ITEM,
  authorizeURL,
  callbackURL,
  codeChallenge,
  finishSignIn,
  loadModels,
  startSignIn,
} from 'test-app/demo/openrouter'
import { FakeBrowser, json } from './fake-browser'

// A test vector computed with Node `crypto`: the verifier is base64url(bytes 0 to 31), and the
// challenge is base64url(SHA-256(verifier)), both with no padding.
const VERIFIER = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8'
const CHALLENGE = '6oZqdX5MOLq_qBJ8vppAnT4fk6AP8UiP9zX8-Rev_9A'
const KEY = 'sk-or-v1-test-0123456789'

/** A browser that comes back from OpenRouter with a code, after `startSignIn` kept the state. */
function callback(query: string, scripts: ConstructorParameters<typeof FakeBrowser>[0] = {}) {
  const browser = new FakeBrowser(scripts, `https://demo.test/ember-marquetry/demo/?${query}`)
  browser.items.set(SIGN_IN_ITEM, JSON.stringify({ verifier: VERIFIER, state: 'STATE-1' }))
  return browser
}

module('Unit | demo | openrouter', function () {
  test('the challenge is base64url(SHA-256(verifier)), with no padding', async function (assert) {
    assert.strictEqual(await codeChallenge(VERIFIER), CHALLENGE)
  })

  test('the callback URL is the origin and the path of the demo, with no query or hash', function (assert) {
    const browser = new FakeBrowser({}, 'https://demo.test/ember-marquetry/demo/?a=1#/route')
    assert.strictEqual(callbackURL(browser.location), 'https://demo.test/ember-marquetry/demo/')
  })

  test('the authorize URL has each parameter', function (assert) {
    const url = new URL(
      authorizeURL({
        callback: 'https://demo.test/ember-marquetry/demo/',
        challenge: CHALLENGE,
        state: 'STATE-1',
      }),
    )
    assert.strictEqual(url.origin + url.pathname, 'https://openrouter.ai/auth')
    assert.deepEqual(Object.fromEntries(url.searchParams), {
      callback_url: 'https://demo.test/ember-marquetry/demo/',
      code_challenge: CHALLENGE,
      code_challenge_method: 'S256',
      state: 'STATE-1',
      key_label: 'Marquetry demo',
      expiration: '1-day',
      limit: '1',
    })
  })

  test('startSignIn keeps only the verifier and the state, and goes to OpenRouter', async function (assert) {
    const browser = new FakeBrowser()
    await startSignIn(browser)

    assert.deepEqual([...browser.items.keys()], [SIGN_IN_ITEM], 'one storage item')
    const stored = JSON.parse(browser.items.get(SIGN_IN_ITEM)!) as Record<string, string>
    assert.deepEqual(Object.keys(stored).sort(), ['state', 'verifier'])
    const token = /^[A-Za-z0-9_-]{43}$/
    assert.true(token.test(stored['verifier']!), '32 random bytes in base64url')
    assert.true(token.test(stored['state']!), '32 random bytes in base64url')
    assert.notStrictEqual(stored['verifier'], stored['state'])

    assert.strictEqual(browser.redirects.length, 1)
    const url = new URL(browser.redirects[0]!)
    assert.strictEqual(
      url.searchParams.get('callback_url'),
      'https://demo.test/ember-marquetry/demo/',
    )
    assert.strictEqual(url.searchParams.get('state'), stored['state'])
    assert.strictEqual(
      url.searchParams.get('code_challenge'),
      await codeChallenge(stored['verifier']!),
    )
    assert.false(url.href.includes(stored['verifier']!), 'the verifier is never in a URL')
    assert.deepEqual(browser.calls, [], 'no request')
  })

  test('a normal load does nothing', async function (assert) {
    const browser = new FakeBrowser()
    assert.strictEqual(await finishSignIn(browser), undefined)
    assert.deepEqual(browser.urls, [])
    assert.deepEqual(browser.calls, [])
  })

  test('the callback exchanges the code for a key, and cleans the URL first', async function (assert) {
    const browser = callback('code=CODE-1&state=STATE-1&ref=nav', {
      [AUTH_KEYS_URL]: () => {
        assert.deepEqual(browser.urls, ['/ember-marquetry/demo/?ref=nav'], 'no code in the URL')
        return json({ key: KEY, user_id: 'user-1' })
      },
    })

    assert.deepEqual(await finishSignIn(browser), { key: KEY })
    assert.deepEqual(browser.calls, [
      {
        url: AUTH_KEYS_URL,
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: { code: 'CODE-1', code_verifier: VERIFIER, code_challenge_method: 'S256' },
      },
    ])
    assert.strictEqual(browser.items.size, 0, 'the verifier is gone')
    assert.false(browser.text.includes(KEY), 'the key is not in the storage or a URL')
  })

  test('the URL keeps its hash route', async function (assert) {
    const browser = new FakeBrowser(
      { [AUTH_KEYS_URL]: () => json({ key: KEY, user_id: 'u' }) },
      'https://demo.test/demo/?code=C&state=STATE-1#/route',
    )
    browser.items.set(SIGN_IN_ITEM, JSON.stringify({ verifier: VERIFIER, state: 'STATE-1' }))
    await finishSignIn(browser)
    assert.deepEqual(browser.urls, ['/demo/#/route'])
  })

  test('a state that does not match stops the sign-in, with no request', async function (assert) {
    const browser = callback('code=CODE-1&state=OTHER')
    assert.deepEqual(await finishSignIn(browser), {
      error:
        'The sign-in did not start on this page, so the demo did not use the code. Sign in again.',
    })
    assert.deepEqual(browser.calls, [])
    assert.strictEqual(browser.items.size, 0)
    assert.deepEqual(browser.urls, ['/ember-marquetry/demo/'])
  })

  test('a code with no stored sign-in stops too', async function (assert) {
    const browser = new FakeBrowser({}, 'https://demo.test/demo/?code=C&state=S')
    const result = await finishSignIn(browser)
    assert.true(result !== undefined && 'error' in result)
    assert.deepEqual(browser.calls, [])
  })

  test('a denial (no code after a sign-in started) says so', async function (assert) {
    const browser = callback('')
    assert.deepEqual(await finishSignIn(browser), {
      error: 'You did not allow the access on OpenRouter, so the demo has no key.',
    })
    assert.strictEqual(browser.items.size, 0)
    assert.deepEqual(browser.calls, [])
  })

  test('each documented error of the exchange has a clear message', async function (assert) {
    const cases: [number, string, string][] = [
      [
        400,
        'Invalid code_challenge_method',
        'OpenRouter refused the sign-in (HTTP 400: Invalid code_challenge_method). Sign in again.',
      ],
      [
        403,
        'Invalid code or code_verifier',
        'OpenRouter refused the code (HTTP 403: Invalid code or code_verifier). Make sure that you are signed in to OpenRouter, then sign in again.',
      ],
      [
        403,
        'Authorization code expired',
        'The sign-in code expired (HTTP 403). A code lasts 10 minutes. Sign in again.',
      ],
      [500, 'Boom', 'OpenRouter answered with HTTP 500. Sign in again.'],
    ]
    for (const [status, message, expected] of cases) {
      const browser = callback('code=C&state=STATE-1', {
        [AUTH_KEYS_URL]: () => json({ error: { code: status, message } }, status),
      })
      assert.deepEqual(await finishSignIn(browser), { error: expected }, `${status} ${message}`)
    }
  })

  test('a network error and an answer with no key have a clear message', async function (assert) {
    const offline = callback('code=C&state=STATE-1', {
      [AUTH_KEYS_URL]: () => new TypeError('Failed to fetch'),
    })
    assert.deepEqual(await finishSignIn(offline), {
      error: 'The demo could not reach OpenRouter (Failed to fetch). Sign in again.',
    })

    const empty = callback('code=C&state=STATE-1', { [AUTH_KEYS_URL]: () => json({}) })
    assert.deepEqual(await finishSignIn(empty), {
      error: 'OpenRouter sent no key. Sign in again.',
    })
  })

  test('loadModels lists the free models first', async function (assert) {
    const browser = new FakeBrowser({
      [MODELS_URL]: () =>
        json({
          data: [{ id: 'a/paid' }, { id: 'b/model:free' }, { id: 'c/other' }, { id: 'd/x:free' }],
        }),
    })
    assert.deepEqual(await loadModels(browser), ['b/model:free', 'd/x:free', 'a/paid', 'c/other'])
    assert.deepEqual(browser.calls[0], {
      url: MODELS_URL,
      method: 'GET',
      headers: {},
      body: undefined,
    })
  })

  test('loadModels gives an empty list when the request fails', async function (assert) {
    const failed = new FakeBrowser({ [MODELS_URL]: () => new TypeError('Failed to fetch') })
    assert.deepEqual(await loadModels(failed), [])
    const bad = new FakeBrowser({ [MODELS_URL]: () => json({ error: 'x' }, 500) })
    assert.deepEqual(await loadModels(bad), [])
    const odd = new FakeBrowser({ [MODELS_URL]: () => json({ data: 'no' }) })
    assert.deepEqual(await loadModels(odd), [])
  })
})
