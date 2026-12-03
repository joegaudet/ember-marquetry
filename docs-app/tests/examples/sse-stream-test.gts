import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SseStream from 'docs-app/examples/sse-stream'

module('Example | sse-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('streamFrom reads Server-Sent Events from a fake fetch', async function () {
    await render(<template><SseStream /></template>)
    const example = new ExampleHarness()
    await example.play()
    const spec = new RenderHarness()
    await spec.read('has', 'card').should.be.true()
    await spec.read('fallbacks').should.eql([])
    await example.output('requests').should.equal('1 request to /api/ui')
    await a11yAudit()
  })
})
