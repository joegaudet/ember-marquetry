import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { GridAreasHarness, WizardPageHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import LayoutGridAreas from 'docs-app/examples/layout-grid-areas'

module('Example | layout-grid-areas', function (hooks) {
  setupRenderingTest(hooks)

  test('a recorded free grid, and a wizard page', async function (assert) {
    await render(<template><LayoutGridAreas /></template>)
    await click('[data-test-play]')
    const grid = new GridAreasHarness('layout')
    assert.deepEqual(grid.shownAreas.sort(), ['header', 'main', 'side'])
    assert.deepEqual(new RenderHarness().fallbacks, [])

    const wizard = new WizardPageHarness('wizard')
    assert.strictEqual(wizard.currentStep, 'Name')
    await wizard.next()
    assert.strictEqual(wizard.currentStep, 'Plan')
    assert.true(wizard.isLastStep)
    await a11yAudit()
  })
})
