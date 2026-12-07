import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { click, fillIn, render, select, waitUntil } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { InspectorHarness } from '@ember-marquetry/inspector/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import Playground from 'test-app/components/playground'
import { catalog } from 'test-app/demo/catalog'
import { recordings } from 'test-app/demo/recordings'
import {
  FakeClients,
  anthropicError,
  anthropicText,
  openaiText,
} from '../../unit/demo/fake-clients'
import { FakeBrowser, json } from '../../unit/demo/fake-browser'
import { AUTH_KEYS_URL, MODELS_URL, SIGN_IN_ITEM, codeChallenge } from 'test-app/demo/openrouter'

const KEY = 'sk-test-0123456789-secret'

/** The text of a recording, cut in small deltas, as a model streams it. */
function deltasOf(name: string): string[] {
  const recording = recordings.find(candidate => candidate.name === name)!
  const text = recording.chunks.map(chunk => chunk.text).join('')
  return text.match(/[\s\S]{1,40}/g) ?? []
}

/** Audits the page in light mode, then with Joinery's `.dark` class on `<html>`. */
async function auditLightAndDark(assert: Assert) {
  const root = document.documentElement
  root.classList.remove('dark')
  await a11yAudit()
  root.classList.add('dark')
  try {
    await a11yAudit()
  } finally {
    root.classList.remove('dark')
  }
  assert.ok(true, 'no axe violation in light and dark mode')
}

const status = () => document.querySelector('[data-test-status]')?.textContent?.trim()
const finished = () => waitUntil(() => status() !== 'Streaming', { timeout: 5000 })

/** Every value in the browser storage, and the URL. */
function storedText(): string {
  const values: string[] = [window.location.href]
  for (const storage of [localStorage, sessionStorage]) {
    for (let index = 0; index < storage.length; index++) {
      const key = storage.key(index)!
      values.push(key, storage.getItem(key) ?? '')
    }
  }
  return values.join('\n')
}

async function useKey(provider: string, baseURL?: string) {
  await click('[data-test-mode="key"]')
  await select('[data-test-provider]', provider)
  // A change of the base URL clears the key, so the key comes last.
  if (baseURL !== undefined) await fillIn('[data-test-base-url]', baseURL)
  await fillIn('[data-test-key]', KEY)
}

module('Integration | demo | playground', function (hooks) {
  setupRenderingTest(hooks)

  hooks.afterEach(function () {
    document.documentElement.classList.remove('dark')
    sessionStorage.clear()
  })

  test('the header is the nav of the site: the logo, the links and the theme switch', async function (assert) {
    await render(<template><Playground /></template>)

    // The logo file of the site, as it is in docs/site/logo.svg: not a copy in the template.
    assert.dom('[data-test-brand] img').hasAttribute('src', '/logo.svg')
    assert.dom('[data-test-brand] img').hasAttribute('alt', '')
    assert.dom('[data-test-brand]').hasText('Marquetry')
    assert.dom('[data-test-brand]').hasAttribute('href', '../')
    assert.dom('nav[aria-label="Site"] a[href="../guide/"]').hasText('Guide')
    assert
      .dom('nav[aria-label="Site"] a[href="https://github.com/joegaudet/ember-marquetry"]')
      .hasText('GitHub')
    assert.dom('[data-test-theme]').exists({ count: 3 })
    // The Ember Workbench footer, as on the landing page and in the guide.
    assert
      .dom('.wb-footer a.wb-name')
      .hasAttribute('href', 'https://joegaudet.com/ember-marquetry/')
    await auditLightAndDark(assert)
  })

  test('the accent is the teal of the site, in light and dark mode', async function (assert) {
    await render(<template><Playground /></template>)
    await click('[data-test-mode="key"]')
    // Joinery's buttons have a transition: read the colour at its end, not on the way.
    const color = (selector: string, property: 'backgroundColor' | 'color') => {
      for (const animation of document.getAnimations()) animation.finish()
      return getComputedStyle(document.querySelector(selector)!)[property]
    }

    const root = document.documentElement
    root.classList.remove('dark')
    assert.strictEqual(color('[data-test-generate]', 'backgroundColor'), 'rgb(15, 118, 110)')
    assert.strictEqual(color('[data-test-mode="key"]', 'backgroundColor'), 'rgb(15, 118, 110)')
    assert.strictEqual(color('[data-test-mode="key"]', 'color'), 'rgb(255, 255, 255)')
    root.classList.add('dark')
    assert.strictEqual(color('[data-test-generate]', 'backgroundColor'), 'rgb(45, 212, 191)')
    assert.strictEqual(color('[data-test-generate]', 'color'), 'rgb(13, 20, 19)')
    root.classList.remove('dark')
    // The band of the header is dark in the two schemes: the bar of each Workbench site.
    assert.strictEqual(color('[data-test-band]', 'backgroundColor'), 'rgb(11, 11, 20)')
    await auditLightAndDark(assert)
  })

  test('recorded mode lists each recording with its prompt, and needs no key', async function (assert) {
    await render(<template><Playground /></template>)

    assert.dom('[data-test-recording]').exists({ count: recordings.length })
    assert.dom('[data-test-recording="charts"]').hasText(recordings[0]!.prompt)
    assert.dom('[data-test-key]').doesNotExist()
    assert.dom('[data-test-empty]').exists()
    assert.strictEqual(status(), 'Ready')
    await auditLightAndDark(assert)
  })

  test('the theme switch puts the page in light, dark or the system mode', async function (assert) {
    await render(<template><Playground /></template>)
    const root = document.documentElement

    await click('[data-test-theme="dark"]')
    assert.true(root.classList.contains('dark'))
    assert.dom('[data-test-theme="dark"]').hasAttribute('aria-pressed', 'true')
    await click('[data-test-theme="light"]')
    assert.false(root.classList.contains('dark'))
    await click('[data-test-theme="system"]')
    assert.strictEqual(localStorage.getItem('marquetry-demo-theme'), null, 'system keeps nothing')
    await auditLightAndDark(assert)
  })

  test('selecting a recording replays it: the UI builds, and the inspector shows the patches', async function (assert) {
    await render(<template><Playground /></template>)
    await select('[data-test-speed]', '4')
    await click('[data-test-recording="charts"]')
    assert.dom('[data-test-recording="charts"]').hasAttribute('aria-pressed', 'true')
    await finished()

    assert.strictEqual(status(), 'Done')
    const ui = new RenderHarness()
    assert.dom(ui.find('visits-card')).includesText('Visits')
    assert.dom(ui.find('browsers-card')).includesText('Browsers')
    assert.dom('[data-test-last-prompt]').includesText(recordings[0]!.prompt)

    const inspector = new InspectorHarness()
    await inspector.select('patches')
    assert.strictEqual(inspector.patches.length, 8)
    assert.deepEqual(inspector.patches[0], { line: 1, op: 'add', path: '/root' })
    await auditLightAndDark(assert)
  })

  test('the sign-up form recording renders a form', async function (assert) {
    await render(<template><Playground /></template>)
    await select('[data-test-speed]', '4')
    await click('[data-test-recording="signup-form"]')
    await finished()

    assert.dom('[data-test-canvas] form').exists()
    assert.deepEqual(new RenderHarness().fallbacks, [])
    await auditLightAndDark(assert)
  })

  test('own-key mode shows the warning, and a key field for the selected provider', async function (assert) {
    await render(<template><Playground /></template>)
    await click('[data-test-mode="key"]')

    assert.dom('[data-test-key-warning]').includesText('Do not use it in production')
    assert.dom('[data-test-key]').hasAttribute('type', 'password')
    assert.dom('[data-test-key]').doesNotHaveAttribute('name')
    assert.dom('[data-test-model]').hasValue('claude-opus-5-5')
    assert.dom('[data-test-base-url]').doesNotExist()

    await select('[data-test-provider]', 'compatible')
    assert.dom('[data-test-base-url]').exists()
    assert.dom('[data-test-model]').hasValue('')
    await auditLightAndDark(assert)
  })

  test('Anthropic: the catalog prompt goes to the model, and the deltas render', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText(deltasOf('charts')) })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('anthropic')
    await fillIn('[data-test-prompt]', 'Show the visits by device')
    await click('[data-test-generate]')
    await finished()

    assert.strictEqual(status(), 'Done')
    const call = clients.anthropicCalls[0]!
    assert.strictEqual(call.body.system, catalog.prompt())
    assert.strictEqual(call.body.model, 'claude-opus-5-5')
    assert.deepEqual(call.body.messages, [{ role: 'user', content: 'Show the visits by device' }])
    assert.deepEqual(clients.anthropicOptions, [{ apiKey: KEY, dangerouslyAllowBrowser: true }])
    assert.deepEqual(clients.openaiOptions, [])
    assert.dom(new RenderHarness().find('visits-card')).includesText('Visits')
    await auditLightAndDark(assert)
  })

  test('OpenAI: the catalog prompt goes to the model, and the deltas render', async function (assert) {
    const clients = new FakeClients({ openai: openaiText(deltasOf('signup-form')) })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('openai')
    await fillIn('[data-test-prompt]', 'A sign-up form')
    await click('[data-test-generate]')
    await finished()

    const call = clients.openaiCalls[0]!
    assert.strictEqual(call.body.model, 'gpt-5.5')
    assert.deepEqual(call.body.messages[0], { role: 'system', content: catalog.prompt() })
    assert.deepEqual(clients.openaiOptions, [{ apiKey: KEY, dangerouslyAllowBrowser: true }])
    assert.deepEqual(clients.anthropicOptions, [])
    assert.dom('[data-test-canvas] form').exists()
    await auditLightAndDark(assert)
  })

  test('OpenAI-compatible: the request goes to the base URL, with the typed model', async function (assert) {
    const clients = new FakeClients({ openai: openaiText(deltasOf('grid-areas')) })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('compatible', 'http://localhost:11434/v1')
    await fillIn('[data-test-model]', 'llama-test')
    await fillIn('[data-test-prompt]', 'A project page')
    await click('[data-test-generate]')
    await finished()

    assert.deepEqual(clients.openaiOptions, [
      { apiKey: KEY, baseURL: 'http://localhost:11434/v1', dangerouslyAllowBrowser: true },
    ])
    assert.strictEqual(clients.openaiCalls[0]?.body.model, 'llama-test')
    assert.deepEqual(clients.openaiCalls[0]?.body.messages[0], {
      role: 'system',
      content: catalog.prompt(),
    })
    assert.dom(new RenderHarness().find('progress-card')).includesText('Progress')
    await auditLightAndDark(assert)
  })

  test('the key is not in the storage or the URL after a run, and "Forget key" clears it', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText(deltasOf('charts')) })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('anthropic')
    await fillIn('[data-test-prompt]', 'Show the visits')
    await click('[data-test-generate]')
    await finished()

    assert.false(storedText().includes(KEY), 'the key is not in the storage or the URL')
    assert.false(
      document.querySelector('[data-test-canvas]')!.textContent!.includes(KEY),
      'the key does not show',
    )

    await click('[data-test-forget-key]')
    assert.dom('[data-test-key]').hasValue('')
    assert.dom('[data-test-generate]').isDisabled('no run without a key')
    await auditLightAndDark(assert)
  })

  test('a change of provider clears the key, so a key never goes to another provider', async function (assert) {
    await render(<template><Playground /></template>)
    await useKey('anthropic')
    await select('[data-test-provider]', 'compatible')
    assert.dom('[data-test-key]').hasValue('')
    await fillIn('[data-test-key]', KEY)
    await fillIn('[data-test-base-url]', 'https://openrouter.ai/api/v1')
    assert.dom('[data-test-key]').hasValue('', 'a change of the base URL clears it too')
    await auditLightAndDark(assert)
  })

  test('an HTTP error shows a clear message', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicError(401, 'invalid x-api-key') })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('anthropic')
    await fillIn('[data-test-prompt]', 'A form')
    await click('[data-test-generate]')
    await finished()

    assert.strictEqual(status(), 'Error')
    assert
      .dom('[data-test-error]')
      .hasText('The provider answered with HTTP 401: invalid x-api-key')
    await auditLightAndDark(assert)
  })

  test('a refusal and an empty answer show a clear message', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText([], 'refusal') })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('anthropic')
    await fillIn('[data-test-prompt]', 'A form')
    await click('[data-test-generate]')
    await finished()
    assert.dom('[data-test-error]').hasText('The model refused this prompt. Try another prompt.')

    clients.scripts.anthropic = anthropicText([])
    await click('[data-test-generate]')
    await finished()
    assert.dom('[data-test-error]').hasText('The model sent an empty answer. Try again.')
    await auditLightAndDark(assert)
  })

  test('Stop aborts the request, and says so', async function (assert) {
    const clients = new FakeClients({
      // Only the root: while the stream is open, the inspector shows its element as "missing".
      anthropic: anthropicText(['{"op":"add","path":"/root","value":"x"}\n'], 'end_turn', {
        hang: true,
      }),
    })
    await render(<template><Playground @clients={{clients}} /></template>)
    await useKey('anthropic')
    await fillIn('[data-test-prompt]', 'A form')
    // The click settles only when the run ends, and the fake waits for the abort.
    const generated = click('[data-test-generate]')
    await waitUntil(() => clients.anthropicCalls.length === 1)
    await click('[data-test-stop]')
    await generated

    assert.strictEqual(status(), 'Stopped')
    assert.true(clients.anthropicCalls[0]!.signal!.aborted, 'the request got the abort')
    assert.dom('[data-test-error]').hasText('You stopped the answer.')
    await auditLightAndDark(assert)
  })

  module('OpenRouter', function () {
    const OR_KEY = 'sk-or-v1-test-0123456789-secret'
    const MODELS = {
      data: [{ id: 'paid/model' }, { id: 'free/model:free' }, { id: 'other/model' }],
    }
    const models = () => json(MODELS)

    /** A browser that comes back from OpenRouter, after the demo kept the verifier and state. */
    function returning(query: string, exchange?: () => Response) {
      const browser = new FakeBrowser(
        { [MODELS_URL]: models, ...(exchange ? { [AUTH_KEYS_URL]: exchange } : {}) },
        `https://demo.test/ember-marquetry/demo/?${query}#/`,
      )
      browser.items.set(SIGN_IN_ITEM, JSON.stringify({ verifier: 'VERIFIER', state: 'STATE-1' }))
      return browser
    }

    const options = () =>
      [...document.querySelectorAll('#demo-models option')].map(
        option => (option as HTMLOptionElement).value,
      )

    test('with no key, OpenRouter offers a sign-in, says who pays, and lists the models', async function (assert) {
      const browser = new FakeBrowser({ [MODELS_URL]: models })
      await render(<template><Playground @browser={{browser}} /></template>)
      await click('[data-test-mode="key"]')
      await select('[data-test-provider]', 'openrouter')

      assert.dom('[data-test-sign-in]').hasText('Sign in with OpenRouter')
      assert.dom('[data-test-sign-in-note]').includesText('your own OpenRouter account pays')
      assert.dom('[data-test-sign-in-note]').includesText('one day')
      assert.dom('[data-test-sign-in-note]').includesText('$1')
      assert.dom('[data-test-sign-in-note]').includesText('memory of this page')
      assert.dom('[data-test-key]').exists('a pasted key works too')
      assert.dom('[data-test-base-url]').doesNotExist()
      assert.dom('[data-test-model]').hasAttribute('list', 'demo-models')
      assert.deepEqual(options(), ['free/model:free', 'paid/model', 'other/model'])
      assert.dom('[data-test-model]').hasValue('free/model:free', 'the first free model')

      await fillIn('[data-test-key]', OR_KEY)
      assert.dom('[data-test-sign-in]').doesNotExist('no sign-in when a key is there')
      await auditLightAndDark(assert)
    })

    test('when the model list does not load, the model field is a free text field', async function (assert) {
      const browser = new FakeBrowser({ [MODELS_URL]: () => new TypeError('Failed to fetch') })
      await render(<template><Playground @browser={{browser}} /></template>)
      await click('[data-test-mode="key"]')
      await select('[data-test-provider]', 'openrouter')

      assert.dom('[data-test-model]').doesNotHaveAttribute('list')
      assert.dom('#demo-models').doesNotExist()
      await fillIn('[data-test-model]', 'typed/model')
      assert.dom('[data-test-model]').hasValue('typed/model')
      await auditLightAndDark(assert)
    })

    test('Sign in keeps the verifier and the state, and goes to OpenRouter', async function (assert) {
      const browser = new FakeBrowser({ [MODELS_URL]: models })
      await render(<template><Playground @browser={{browser}} /></template>)
      await click('[data-test-mode="key"]')
      await select('[data-test-provider]', 'openrouter')
      await click('[data-test-sign-in]')

      const stored = JSON.parse(browser.items.get(SIGN_IN_ITEM)!) as Record<string, string>
      assert.deepEqual(Object.keys(stored).sort(), ['state', 'verifier'])
      const url = new URL(browser.redirects[0]!)
      assert.strictEqual(url.origin + url.pathname, 'https://openrouter.ai/auth')
      assert.deepEqual(Object.fromEntries(url.searchParams), {
        callback_url: 'https://demo.test/ember-marquetry/demo/',
        code_challenge: await codeChallenge(stored['verifier']!),
        code_challenge_method: 'S256',
        state: stored['state']!,
        key_label: 'Marquetry demo',
        expiration: '1-day',
        limit: '1',
      })
      await auditLightAndDark(assert)
    })

    test('the callback gets a key in memory only, cleans the URL, and the key calls OpenRouter', async function (assert) {
      const browser = returning('code=CODE-1&state=STATE-1', () =>
        json({ key: OR_KEY, user_id: 'user-1' }),
      )
      const clients = new FakeClients({ openai: openaiText(deltasOf('signup-form')) })
      await render(<template><Playground @browser={{browser}} @clients={{clients}} /></template>)

      const exchange = browser.calls.find(call => call.url === AUTH_KEYS_URL)!
      assert.deepEqual(exchange.body, {
        code: 'CODE-1',
        code_verifier: 'VERIFIER',
        code_challenge_method: 'S256',
      })
      assert.deepEqual(browser.urls, ['/ember-marquetry/demo/#/'], 'no code or state in the URL')
      assert.dom('[data-test-mode="key"]').hasAttribute('aria-pressed', 'true')
      assert.dom('[data-test-provider]').hasValue('openrouter')
      assert.dom('[data-test-key]').hasValue(OR_KEY)
      assert.dom('[data-test-sign-in-message]').hasText('You signed in with OpenRouter.')
      assert.false(browser.text.includes(OR_KEY), 'the key is not in the fake storage or URL')
      assert.false(storedText().includes(OR_KEY), 'the key is not in the real storage or URL')

      await fillIn('[data-test-prompt]', 'A sign-up form')
      await click('[data-test-generate]')
      await finished()
      assert.deepEqual(clients.openaiOptions, [
        { apiKey: OR_KEY, baseURL: 'https://openrouter.ai/api/v1', dangerouslyAllowBrowser: true },
      ])
      assert.strictEqual(clients.openaiCalls[0]?.body.model, 'free/model:free')

      await click('[data-test-forget-key]')
      assert.dom('[data-test-key]').hasValue('')
      assert.dom('[data-test-sign-in]').exists()
      await auditLightAndDark(assert)
    })

    test('a state that does not match shows a message, and sends no code', async function (assert) {
      const browser = returning('code=CODE-1&state=OTHER')
      await render(<template><Playground @browser={{browser}} /></template>)

      assert
        .dom('[data-test-sign-in-message]')
        .hasText(
          'The sign-in did not start on this page, so the demo did not use the code. Sign in again.',
        )
      assert.dom('[data-test-sign-in-message]').hasAttribute('role', 'alert')
      assert.notOk(browser.calls.some(call => call.url === AUTH_KEYS_URL))
      assert.dom('[data-test-key]').hasValue('')
      await auditLightAndDark(assert)
    })

    test('a denial shows a message', async function (assert) {
      const browser = returning('')
      await render(<template><Playground @browser={{browser}} /></template>)

      assert
        .dom('[data-test-sign-in-message]')
        .hasText('You did not allow the access on OpenRouter, so the demo has no key.')
      assert.dom('[data-test-sign-in]').exists()
      await auditLightAndDark(assert)
    })

    test('a 403 from the exchange shows a clear message', async function (assert) {
      const browser = returning('code=OLD&state=STATE-1', () =>
        json({ error: { code: 403, message: 'Authorization code expired' } }, 403),
      )
      await render(<template><Playground @browser={{browser}} /></template>)

      assert
        .dom('[data-test-sign-in-message]')
        .hasText('The sign-in code expired (HTTP 403). A code lasts 10 minutes. Sign in again.')
      assert.dom('[data-test-key]').hasValue('')
      await auditLightAndDark(assert)
    })
  })
})
