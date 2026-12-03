import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SafetyUrls from 'docs-app/examples/safety-urls'

module('Example | safety-urls', function (hooks) {
  setupRenderingTest(hooks)

  test('a URL off the allow-list and a script URL do not render', async function () {
    await render(<template><SafetyUrls /></template>)
    const example = new ExampleHarness()
    // Only the link on the allow-list renders.
    await example.links().should.eql(['https://example.com/docs'])
    await new RenderHarness().read('fallbacks').should.eql(['other-host', 'script'])
    await example.output('errors').should.include('script')
    await a11yAudit()
  })
})
