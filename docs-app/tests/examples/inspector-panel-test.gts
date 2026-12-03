import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { InspectorHarness } from '@ember-marquetry/inspector/test-support'
import InspectorPanel from 'docs-app/examples/inspector-panel'

module('Example | inspector-panel', function (hooks) {
  setupRenderingTest(hooks)

  test('the inspector shows the patches and the state of a recorded stream', async function () {
    await render(<template><InspectorPanel /></template>)
    await new ExampleHarness().play()
    const inspector = new InspectorHarness()
    await inspector.select('patches')
    await inspector.read('patches').should.have.length(9)
    await inspector.read('patches').should.deep.include({ line: 1, op: 'add', path: '/root' })
    await inspector.select('spec')
    await inspector.read('tree').should.deep.include({ id: 'card', type: 'Card', depth: 0 })
    await a11yAudit()
  })
})
