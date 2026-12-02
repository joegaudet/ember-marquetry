import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SafetyUrls from 'docs-app/examples/safety-urls'

module('Example | safety-urls', function (hooks) {
  setupRenderingTest(hooks)

  test('a URL off the allow-list and a script URL do not render', async function (assert) {
    await render(<template><SafetyUrls /></template>)
    const spec = new RenderHarness()
    assert.dom(spec.find('docs')).hasAttribute('href', 'https://example.com/docs')
    assert.deepEqual(spec.fallbacks.sort(), ['other-host', 'script'])
    assert.dom('a[href^="javascript"]').doesNotExist()
    assert.dom('a[href^="https://evil.example"]').doesNotExist()
    assert.dom('[data-test-errors]').includesText('script')
    await a11yAudit()
  })
})
