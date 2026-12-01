import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ProgressHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Progress', function (hooks) {
  setupRenderingTest(hooks)

  test('it shows the value from the state, the max and the label', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Progress',
          props: { label: 'Upload', value: { $state: '/done' }, max: 50 },
        },
      },
      { state: { done: 20 } },
    )
    const progress = new ProgressHarness('root')

    assert.strictEqual(progress.element, scene.harness.find('root'))
    assert.strictEqual(progress.label, 'Upload')
    assert.strictEqual(progress.value, 20)
    assert.strictEqual(progress.max, 50)
    assert.strictEqual(progress.percent, 40)
    await a11yAudit()
  })

  test('without a value, it is indeterminate', async function (assert) {
    await renderSpec({ root: { type: 'Progress', props: { label: 'Loading' } } })
    const progress = new ProgressHarness('root')

    assert.true(progress.isIndeterminate)
    await a11yAudit()
  })
})
