import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SpecMixed from 'docs-app/examples/spec-mixed'

module('Example | spec-mixed', function (hooks) {
  setupRenderingTest(hooks)

  test('in mixed mode, prose and patches arrive in one reply', async function (assert) {
    await render(<template><SpecMixed /></template>)
    await click('[data-test-play]')
    assert.dom('[data-test-prose]').hasText('Here is the status of the build. It passed.')
    assert.true(new RenderHarness().has('status'), 'the patch lines made a spec')
    assert.dom('[data-test-errors]').hasText('0 bad lines')
    await a11yAudit()
  })
})
