import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { McpAppHarness } from '@ember-marquetry/chat/test-support'
import ChatMcpAppRefused from 'docs-app/examples/chat-mcp-app-refused'

module('Example | chat-mcp-app-refused', function (hooks) {
  setupRenderingTest(hooks)

  test('an MCP App with a proxy on the origin of the page does not load', async function (assert) {
    await render(<template><ChatMcpAppRefused /></template>)
    const app = new McpAppHarness('w1')
    assert.strictEqual(app.frame, null, 'no frame')
    assert.true(app.error.includes('another origin'), app.error)
    await a11yAudit()
  })
})
