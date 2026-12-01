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

    assert.dom('[data-test-key-warning]').includesText('not for production')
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
})
