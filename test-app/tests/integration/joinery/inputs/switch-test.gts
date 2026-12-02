import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { SwitchHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Switch', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds checked to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Switch',
          props: { label: 'Dark mode', checked: { $bind: '/dark' }, size: 'sm' },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { dark: true } },
    )
    const toggle = new SwitchHarness('root')

    assert.strictEqual(toggle.label, 'Dark mode')
    assert.strictEqual(toggle.size, 'sm')
    assert.true(toggle.isChecked)
    await toggle.toggle()
    assert.strictEqual(scene.state['dark'], false)
    assert.strictEqual(scene.state['touched'], true)
    await a11yAudit()
  })

  test('a disabled switch does not change', async function (assert) {
    await renderSpec({ root: { type: 'Switch', props: { label: 'Wi-Fi', disabled: true } } })
    const toggle = new SwitchHarness('root')

    assert.true(toggle.isDisabled)
    await a11yAudit()
  })

  test('with no binding and no value, it keeps its own state', async function (assert) {
    await renderSpec({ root: { type: 'Switch', props: { label: 'Wi-Fi' } } })
    const toggle = new SwitchHarness('root')

    await toggle.toggle()
    assert.true(toggle.isChecked)
  })
})
