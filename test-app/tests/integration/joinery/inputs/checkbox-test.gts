import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CheckboxHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Checkbox', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds checked to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Checkbox',
          props: { label: 'Accept the terms', checked: { $bind: '/accepted' } },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { accepted: false } },
    )
    const checkbox = new CheckboxHarness('root')

    assert.strictEqual(checkbox.label, 'Accept the terms')
    assert.false(checkbox.isChecked)
    await checkbox.toggle()
    assert.strictEqual(scene.state['accepted'], true)
    assert.strictEqual(scene.state['touched'], true)
    assert.true(checkbox.isChecked)
    await a11yAudit()
  })

  test('without a binding, it keeps its own state', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Checkbox', props: { label: 'Remember me', checked: true, required: true } },
    })
    const checkbox = new CheckboxHarness('root')

    assert.true(checkbox.isChecked)
    assert.true(checkbox.isRequired)
    await checkbox.uncheck()
    assert.false(checkbox.isChecked)
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('with no binding and no value, it keeps its own state', async function (assert) {
    await renderSpec({ root: { type: 'Checkbox', props: { label: 'Subscribe' } } })
    const checkbox = new CheckboxHarness('root')

    await checkbox.check()
    assert.true(checkbox.isChecked)
  })
})
