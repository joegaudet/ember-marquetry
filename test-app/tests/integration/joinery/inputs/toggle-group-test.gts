import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ToggleGroupHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = [
  { value: 'left', label: 'Left' },
  { value: 'center', label: 'Center' },
  { value: 'right', label: 'Right', disabled: true },
]

module('Integration | joinery | ToggleGroup', function (hooks) {
  setupRenderingTest(hooks)

  test('a single group binds one value', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'ToggleGroup',
          props: { label: 'Align', type: 'single', value: { $bind: '/align' }, options },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { align: 'left' } },
    )
    const group = new ToggleGroupHarness('root')

    assert.strictEqual(group.type, 'single')
    assert.deepEqual(group.itemValues, ['left', 'center', 'right'])
    assert.deepEqual(group.value, ['left'])
    assert.strictEqual(group.element.getAttribute('aria-labelledby') !== null, true)
    await group.toggle('center')
    assert.strictEqual(scene.state['align'], 'center')
    assert.strictEqual(scene.state['touched'], true)
    assert.deepEqual(group.value, ['center'])
    await a11yAudit()
  })

  test('a multiple group binds a list of values', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'ToggleGroup',
          props: {
            label: 'Style',
            type: 'multiple',
            value: { $bind: '/style' },
            options: [
              { value: 'bold', label: 'Bold' },
              { value: 'italic', label: 'Italic' },
            ],
            variant: 'outline',
          },
        },
      },
      { state: { style: ['bold'] } },
    )
    const group = new ToggleGroupHarness('root')

    assert.strictEqual(group.type, 'multiple')
    assert.strictEqual(group.variant, 'outline')
    await group.toggle('italic')
    assert.deepEqual(scene.state['style'], ['bold', 'italic'])
    await group.toggle('bold')
    assert.deepEqual(scene.state['style'], ['italic'])
    await a11yAudit()
  })

  test('with no binding and no value, it keeps its own value', async function (assert) {
    await renderSpec({
      root: { type: 'ToggleGroup', props: { label: 'Align', type: 'single', options } },
    })
    const group = new ToggleGroupHarness('root')

    assert.deepEqual(group.value, [])
    await group.toggle('left')
    assert.deepEqual(group.value, ['left'])
  })
})
