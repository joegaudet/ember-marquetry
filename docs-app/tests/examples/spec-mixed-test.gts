import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SpecMixed from 'docs-app/examples/spec-mixed'

module('Example | spec-mixed', function (hooks) {
  setupRenderingTest(hooks)

  test('in mixed mode, prose and patches arrive in one reply', async function () {
    await render(<template><SpecMixed /></template>)
    const example = new ExampleHarness()
    await example.play()
    await example.output('prose').should.equal('Here is the status of the build. It passed.')
    // The patch lines made a spec.
    await new RenderHarness().read('has', 'status').should.be.true()
    await example.output('errors').should.equal('0 bad lines')
    await a11yAudit()
  })
})
