import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import Example from 'docs-app/examples/ai-sdk-transport'

module('Example | ai-sdk-transport', function (hooks) {
  setupRenderingTest(hooks)

  test('a recorded stream becomes agent events: text and a surface', async function (assert) {
    await render(<template><Example /></template>)
    const chat = new ChatHarness()
    await chat.send('How is the build?')
    const reply = chat.messages[1]!
    assert.true(reply.text.includes('The build passed.'), reply.text)
    assert.true(new RenderHarness().has('status'), 'the spec patches made a surface')
    assert.deepEqual(new RenderHarness().fallbacks, [])
    await a11yAudit()
  })
})
