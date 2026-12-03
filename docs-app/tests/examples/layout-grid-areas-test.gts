import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { GridAreasHarness, WizardPageHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import LayoutGridAreas from 'docs-app/examples/layout-grid-areas'

module('Example | layout-grid-areas', function (hooks) {
  setupRenderingTest(hooks)

  test('a recorded free grid, and a wizard page', async function () {
    await render(<template><LayoutGridAreas /></template>)
    await new ExampleHarness().play()
    await new GridAreasHarness('layout').read('shownAreas').should.eql(['header', 'main', 'side'])
    await new RenderHarness().read('fallbacks').should.eql([])

    const wizard = new WizardPageHarness('wizard')
    await wizard.read('currentStep').should.equal('Name')
    await wizard.next()
    await wizard.read('currentStep').should.equal('Plan')
    await wizard.read('isLastStep').should.be.true()
    await a11yAudit()
  })
})
