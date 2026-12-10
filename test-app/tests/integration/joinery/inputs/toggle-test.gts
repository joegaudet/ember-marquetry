import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ToggleHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Toggle', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds pressed to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Toggle',
          props: { label: 'Bold', icon: 'zap', pressed: { $bind: '/bold' }, variant: 'outline' },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { bold: false } },
    )
    const toggle = new ToggleHarness('root')

    assert.strictEqual(toggle.element, scene.harness.find('root'))
    await scene.harness.textOf(toggle.element).should.equal('Bold')
    assert.false(toggle.isPressed)
    await toggle.toggle()
    assert.strictEqual(scene.state['bold'], true)
    assert.strictEqual(scene.state['touched'], true)
    assert.true(toggle.isPressed)
    await a11yAudit()
  })

  test('with hideLabel, the label is the accessible name of the icon', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Toggle',
        props: { label: 'Star', icon: 'star', hideLabel: true, pressed: true },
      },
    })
    const toggle = new ToggleHarness('root')

    await scene.harness.attributeOf(toggle.element, 'aria-label').should.equal('Star')
    await scene.harness.textOf(toggle.element).should.equal('')
    assert.true(toggle.isPressed)
    await toggle.toggle()
    assert.false(toggle.isPressed)
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('with no binding and no value, it keeps its own state', async function (assert) {
    await renderSpec({ root: { type: 'Toggle', props: { label: 'Bold' } } })
    const toggle = new ToggleHarness('root')

    await toggle.toggle()
    assert.true(toggle.isPressed)
  })
})
