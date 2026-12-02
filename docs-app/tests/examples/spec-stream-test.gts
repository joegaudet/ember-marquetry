import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { GridAreasHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SpecStream from 'docs-app/examples/spec-stream'

module('Example | spec-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('each patch line builds the flat spec, and the render follows it', async function (assert) {
    await render(<template><SpecStream /></template>)
    assert.dom('[data-test-patch-count]').hasText('0 patches')

    await click('[data-test-play]')
    assert.dom('[data-test-patch-count]').hasText('11 patches')
    assert.dom('[data-test-spec-json]').includesText('"root": "layout"')
    assert.dom('[data-test-spec-json]').includesText('"type": "GridAreas"')
    assert.deepEqual(new GridAreasHarness('layout').shownAreas.sort(), ['header', 'main', 'side'])
    assert.deepEqual(new RenderHarness().fallbacks, [])
    await a11yAudit()
  })
})
