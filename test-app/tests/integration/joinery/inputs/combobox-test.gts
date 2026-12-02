import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ComboboxHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = [
  { value: 'next', label: 'Next.js' },
  { value: 'svelte', label: 'SvelteKit' },
  { value: 'remix', label: 'Remix', disabled: true },
]

module('Integration | joinery | Combobox', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Combobox',
          props: {
            label: 'Framework',
            value: { $bind: '/framework' },
            options,
            placeholder: 'Find a framework',
          },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { framework: 'next' } },
    )
    const combobox = new ComboboxHarness('root')

    assert.strictEqual(combobox.label, 'Framework')
    assert.strictEqual(combobox.placeholder, 'Find a framework')
    assert.strictEqual(combobox.inputValue, 'Next.js')

    await combobox.open()
    assert.deepEqual(combobox.items, ['Next.js', 'SvelteKit', 'Remix'])
    assert.true(combobox.isItemDisabled('Remix'))
    await a11yAudit()
    await combobox.select('SvelteKit')
    assert.strictEqual(scene.state['framework'], 'svelte')
    assert.strictEqual(scene.state['touched'], true)
    assert.strictEqual(combobox.inputValue, 'SvelteKit')
  })

  test('the text filters the options, and no match shows the empty text', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Combobox', props: { label: 'Framework', options } },
    })
    const combobox = new ComboboxHarness('root')

    await combobox.type('sve')
    assert.deepEqual(combobox.items, ['SvelteKit'])
    await combobox.type('zzz')
    assert.true(combobox.isEmpty)
    assert.strictEqual(combobox.emptyText, 'No results.')
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('with no binding and no value, it keeps the selected option', async function (assert) {
    await renderSpec({ root: { type: 'Combobox', props: { label: 'Framework', options } } })
    const combobox = new ComboboxHarness('root')

    await combobox.open()
    await combobox.select('SvelteKit')
    assert.strictEqual(combobox.inputValue, 'SvelteKit')
  })
})
