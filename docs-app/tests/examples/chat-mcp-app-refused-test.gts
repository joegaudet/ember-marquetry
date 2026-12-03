import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { McpAppHarness } from '@ember-marquetry/chat/test-support'
import ChatMcpAppRefused from 'docs-app/examples/chat-mcp-app-refused'

module('Example | chat-mcp-app-refused', function (hooks) {
  setupRenderingTest(hooks)

  test('an MCP App with a proxy on the origin of the page does not load', async function () {
    await render(<template><ChatMcpAppRefused /></template>)
    const app = new McpAppHarness('w1')
    await app.read('frame').should.be.null()
    await app.read('error').should.include('another origin')
    await a11yAudit()
  })
})
