import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { SelectHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = [
  { value: 'apple', label: 'Apple' },
  { value: 'banana', label: 'Banana' },
  { value: 'cherry', label: 'Cherry', disabled: true },
]

module('Integration | joinery | Select', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Select',
          props: { label: 'Fruit', value: { $bind: '/fruit' }, options, placeholder: 'Select' },
          on: { change: { action: 'pick', params: { fruit: { $state: '/fruit' } } } },
        },
      },
      { state: { fruit: 'apple' } },
    )
    const select = new SelectHarness('root')

    assert.strictEqual(select.label, 'Fruit')
    assert.strictEqual(select.value, 'apple')
    assert.strictEqual(select.valueText, 'Apple')

    await select.open()
    assert.deepEqual(select.optionTexts, ['Apple', 'Banana', 'Cherry'])
    await a11yAudit()
    await select.select('banana')
    assert.strictEqual(scene.state['fruit'], 'banana')
    assert.strictEqual(select.valueText, 'Banana')
    assert.strictEqual(scene.errors[0]?.code, 'unknown-action', 'only catalog actions run')
    await a11yAudit()
  })

  test('without a binding, it keeps its own value and shows the placeholder', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Select', props: { label: 'Fruit', options, placeholder: 'Select a fruit' } },
    })
    const select = new SelectHarness('root')

    assert.true(select.isPlaceholder)
    assert.strictEqual(select.valueText, 'Select a fruit')
    await select.select('banana')
    assert.strictEqual(select.value, 'banana')
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('the keyboard selects an option', async function (assert) {
    const scene = await renderSpec(
      { root: { type: 'Select', props: { label: 'Fruit', value: { $bind: '/fruit' }, options } } },
      { state: { fruit: 'apple' } },
    )
    const select = new SelectHarness('root')

    await select.open()
    await select.pressKey('ArrowDown')
    await select.pressKey('Enter')
    assert.strictEqual(scene.state['fruit'], 'banana')
    assert.false(select.isOpen)
  })
})
