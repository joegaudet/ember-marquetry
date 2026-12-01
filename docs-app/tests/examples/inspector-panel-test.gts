import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { InspectorHarness } from '@ember-marquetry/inspector/test-support'
import InspectorPanel from 'docs-app/examples/inspector-panel'

module('Example | inspector-panel', function (hooks) {
  setupRenderingTest(hooks)

  test('the inspector shows the patches and the state of a recorded stream', async function (assert) {
    await render(<template><InspectorPanel /></template>)
    await click('[data-test-play]')
    const inspector = new InspectorHarness()
    await inspector.select('patches')
    assert.strictEqual(inspector.patches.length, 9)
    assert.deepEqual(inspector.patches[0], { line: 1, op: 'add', path: '/root' })
    await inspector.select('spec')
    assert.strictEqual(inspector.tree[0]!.type, 'Card')
    await a11yAudit()
  })
})
