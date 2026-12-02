import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { SpinnerHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Spinner', function (hooks) {
  setupRenderingTest(hooks)

  test('it is a status with a label', async function (assert) {
    await renderSpec({
      root: { type: 'Stack', children: ['plain', 'named'] },
      plain: { type: 'Spinner' },
      named: { type: 'Spinner', props: { label: 'Saving' } },
    })

    assert.strictEqual(new SpinnerHarness('plain').role, 'status')
    assert.strictEqual(new SpinnerHarness('plain').label, 'Loading')
    assert.strictEqual(new SpinnerHarness('named').label, 'Saving')
    await a11yAudit()
  })
})
