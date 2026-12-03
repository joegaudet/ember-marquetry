import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import Example from 'docs-app/examples/ai-sdk-transport'

module('Example | ai-sdk-transport', function (hooks) {
  setupRenderingTest(hooks)

  test('a recorded stream becomes agent events: text and a surface', async function () {
    await render(<template><Example /></template>)
    const chat = new ChatHarness()
    await chat.send('How is the build?')
    await chat.messages[1]!.read('text').should.include('The build passed.')
    // The spec patches made a surface.
    const spec = new RenderHarness()
    await spec.read('has', 'status').should.be.true()
    await spec.read('fallbacks').should.eql([])
    await a11yAudit()
  })
})
