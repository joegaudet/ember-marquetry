import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SseJsonlTransport from 'docs-app/examples/sse-jsonl-transport'

module('Example | sse-jsonl-transport', function (hooks) {
  setupRenderingTest(hooks)

  test('jsonlTransport posts the prompt, and the JSONL patches make the surface main', async function (assert) {
    await render(<template><SseJsonlTransport /></template>)
    const chat = new ChatHarness()
    await chat.send('Make a form to create an account')
    assert.strictEqual(chat.messages.length, 2)
    const spec = new RenderHarness()
    assert.true(spec.has('card'), 'the surface renders')
    assert.deepEqual(spec.fallbacks, [])
    assert.dom('[data-test-request]').includesText('"prompt": "Make a form to create an account"')
    await a11yAudit()
  })
})
