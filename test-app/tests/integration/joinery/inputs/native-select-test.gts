import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { NativeSelectHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = [
  { value: 'ca', label: 'Canada' },
  { value: 'fr', label: 'France' },
  { value: 'jp', label: 'Japan', disabled: true },
]

module('Integration | joinery | NativeSelect', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'NativeSelect',
          props: { label: 'Country', value: { $bind: '/country' }, options, size: 'sm' },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { country: 'ca' } },
    )
    const select = new NativeSelectHarness('root')

    assert.strictEqual(select.label, 'Country')
    assert.strictEqual(select.value, 'ca')
    assert.deepEqual(select.optionTexts, ['Canada', 'France', 'Japan'])
    assert.strictEqual(select.size, 'sm')

    await select.select('fr')
    assert.strictEqual(scene.state['country'], 'fr')
    assert.strictEqual(scene.state['touched'], true)
    assert.strictEqual(select.selectedText, 'France')
    await a11yAudit()
  })

  test('without a binding, it shows the placeholder and keeps its own value', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'NativeSelect', props: { label: 'Country', options, placeholder: 'Select' } },
    })
    const select = new NativeSelectHarness('root')

    assert.strictEqual(select.value, '')
    assert.strictEqual(select.selectedText, 'Select')
    await select.select('fr')
    assert.strictEqual(select.value, 'fr')
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })
})
