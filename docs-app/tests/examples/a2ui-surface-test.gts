import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import A2uiSurface from 'docs-app/examples/a2ui-surface'

module('Example | a2ui-surface', function (hooks) {
  setupRenderingTest(hooks)

  test('A2UI messages become a spec for the A2UI catalog', async function (assert) {
    await render(<template><A2uiSurface /></template>)
    const spec = new RenderHarness()
    assert.dom(spec.find('name')).hasText('Jane Doe', 'updateDataModel wrote the state')
    assert.deepEqual(spec.fallbacks, [])
    assert.dom('[data-test-issues]').includesText('theme')

    await new ButtonHarness('follow').click()
    assert.dom('[data-test-sent]').includesText('"name": "follow"')
    await a11yAudit()
  })
})
