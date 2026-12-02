import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { SliderHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Slider', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Slider',
          props: { label: 'Volume', value: { $bind: '/volume' }, min: 0, max: 10, step: 2 },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { volume: 4 } },
    )
    const slider = new SliderHarness('root')

    assert.deepEqual(slider.labels, ['Volume'])
    assert.deepEqual(slider.value, [4])
    assert.strictEqual(slider.min, 0)
    assert.strictEqual(slider.max, 10)

    await slider.press('ArrowRight')
    assert.strictEqual(scene.state['volume'], 6)
    assert.strictEqual(scene.state['touched'], true)
    assert.deepEqual(slider.value, [6])
    await a11yAudit()
  })

  test('without a binding, it keeps its own value', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Slider', props: { label: 'Zoom', value: 50, orientation: 'vertical' } },
    })
    const slider = new SliderHarness('root')

    assert.strictEqual(slider.orientation, 'vertical')
    await slider.press('ArrowUp')
    assert.deepEqual(slider.value, [51])
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('with no binding and no value, it keeps its own value', async function (assert) {
    await renderSpec({ root: { type: 'Slider', props: { label: 'Zoom' } } })
    const slider = new SliderHarness('root')

    await slider.press('ArrowRight')
    assert.deepEqual(slider.value, [1])
  })
})
