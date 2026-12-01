import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SseStream from 'docs-app/examples/sse-stream'

module('Example | sse-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('streamFrom reads Server-Sent Events from a fake fetch', async function (assert) {
    await render(<template><SseStream /></template>)
    await click('[data-test-play]')
    assert.true(new RenderHarness().has('card'))
    assert.deepEqual(new RenderHarness().fallbacks, [])
    assert.dom('[data-test-requests]').hasText('1 request to /api/ui')
    await a11yAudit()
  })
})
