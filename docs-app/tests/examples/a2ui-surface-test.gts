import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import A2uiSurface from 'docs-app/examples/a2ui-surface'

module('Example | a2ui-surface', function (hooks) {
  setupRenderingTest(hooks)

  test('A2UI messages become a spec for the A2UI catalog', async function () {
    await render(<template><A2uiSurface /></template>)
    const example = new ExampleHarness()
    const spec = new RenderHarness()
    // updateDataModel wrote the state.
    await spec.text('name').should.equal('Jane Doe')
    await spec.read('fallbacks').should.eql([])
    await example.output('issues').should.include('theme')

    await new ButtonHarness('follow').click()
    await example.output('sent').should.include('"name": "follow"')
    await a11yAudit()
  })
})
