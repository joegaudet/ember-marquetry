import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SseJsonlTransport from 'docs-app/examples/sse-jsonl-transport'

module('Example | sse-jsonl-transport', function (hooks) {
  setupRenderingTest(hooks)

  test('jsonlTransport posts the prompt, and the JSONL patches make the surface main', async function () {
    await render(<template><SseJsonlTransport /></template>)
    const chat = new ChatHarness()
    await chat.send('Make a form to create an account')
    await chat.read('messages').should.have.length(2)
    // The surface renders.
    const spec = new RenderHarness()
    await spec.read('has', 'card').should.be.true()
    await spec.read('fallbacks').should.eql([])
    await new ExampleHarness()
      .output('request')
      .should.include('"prompt": "Make a form to create an account"')
    await a11yAudit()
  })
})
