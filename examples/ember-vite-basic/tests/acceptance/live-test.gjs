import { module, test } from 'qunit'
import { visit } from '@ember/test-helpers'
import { setupApplicationTest } from 'ember-qunit'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'

const lines = [
  '{"op":"add","path":"/root","value":"card"}',
  '{"op":"add","path":"/elements/card","value":{"type":"Card","props":{"title":"Hello from the model"}}}',
]

module('Acceptance | live', function (hooks) {
  setupApplicationTest(hooks)

  let realFetch
  let requests
  hooks.beforeEach(function () {
    realFetch = window.fetch
    requests = []
    // No test calls the network: this fetch gives a fixed JSONL stream.
    window.fetch = async (url, init) => {
      requests.push({ url: String(url), body: JSON.parse(init.body) })
      return new Response(lines.join('\n') + '\n', {
        headers: { 'content-type': 'application/x-ndjson' },
      })
    }
  })
  hooks.afterEach(function () {
    window.fetch = realFetch
  })

  test('a prompt streams a spec from the server into the page', async function (assert) {
    await visit('/live')
    const page = new RenderHarness()
    await page.fillInto('[data-test-prompt]', 'Say hello')
    await page.clickOn('[data-test-generate]')

    assert.strictEqual(requests.length, 1)
    assert.strictEqual(requests[0].url, 'http://127.0.0.1:8787/api/ui')
    assert.deepEqual(requests[0].body, { prompt: 'Say hello' })
    await page.textOf('[data-test-live]').should.include('Hello from the model')

    await a11yAudit()
  })

  test('the theme switch sets dark or light mode, and keeps the choice', async function (assert) {
    const root = document.documentElement
    try {
      await visit('/live')
      const page = new RenderHarness()
      await page.clickOn('[data-test-theme="dark"]')
      assert.true(root.classList.contains('dark'), 'dark mode is on')
      await page.attributeOf('[data-test-theme="dark"]', 'aria-pressed').should.equal('true')
      assert.strictEqual(localStorage.getItem('marquetry-theme'), 'dark')
      await a11yAudit()

      await page.clickOn('[data-test-theme="light"]')
      assert.false(root.classList.contains('dark'), 'light mode is on')
      assert.strictEqual(localStorage.getItem('marquetry-theme'), 'light')
    } finally {
      root.classList.remove('dark')
      localStorage.removeItem('marquetry-theme')
    }
  })

  test('an example prompt fills the prompt field', async function (assert) {
    await visit('/live')
    const page = new RenderHarness()
    // The canvas shows an empty state first.
    await page.countOf('[data-test-empty]').should.be.above(0)
    await page.clickOn('[data-test-example="0"]')
    await page.inputValue('[data-test-prompt]').should.match(/dashboard/i)
    assert.strictEqual(requests.length, 0, 'an example does not send the prompt')

    await a11yAudit()
  })
})
