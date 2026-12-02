import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RadioGroupHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = [
  { value: 'monthly', label: 'Monthly' },
  { value: 'yearly', label: 'Yearly' },
  { value: 'lifetime', label: 'Lifetime', disabled: true },
]

module('Integration | joinery | RadioGroup', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'RadioGroup',
          props: { label: 'Plan', value: { $bind: '/plan' }, options },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { plan: 'monthly' } },
    )
    const group = new RadioGroupHarness('root')

    assert.strictEqual(group.label, 'Plan')
    assert.deepEqual(group.options, ['monthly', 'yearly', 'lifetime'])
    assert.strictEqual(group.labelOf('yearly'), 'Yearly')
    assert.true(group.isItemDisabled('lifetime'))
    assert.strictEqual(group.value, 'monthly')

    await group.choose('yearly')
    assert.strictEqual(scene.state['plan'], 'yearly')
    assert.strictEqual(scene.state['touched'], true)
    assert.strictEqual(group.value, 'yearly')
    await a11yAudit()
  })

  test('without a binding, it keeps its own value', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'RadioGroup',
        props: { label: 'Plan', options, orientation: 'horizontal', description: 'Pick one.' },
      },
    })
    const group = new RadioGroupHarness('root')

    assert.strictEqual(group.value, null)
    assert.strictEqual(group.orientation, 'horizontal')
    await group.choose('monthly')
    assert.strictEqual(group.value, 'monthly')
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })
})
