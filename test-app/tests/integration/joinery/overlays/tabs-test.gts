import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { TabsHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const tabs = {
  root: { type: 'Tabs', props: { label: 'Account' }, children: ['profile', 'billing', 'team'] },
  profile: { type: 'Tab', props: { label: 'Profile' }, children: ['a'] },
  billing: { type: 'Tab', props: { label: 'Billing' }, children: ['b'] },
  team: { type: 'Tab', props: { label: 'Team', disabled: true }, children: ['c'] },
  a: { type: 'Text', props: { text: 'Profile panel' } },
  b: { type: 'Text', props: { text: 'Billing panel' } },
  c: { type: 'Text', props: { text: 'Team panel' } },
}

module('Integration | joinery | Tabs', function (hooks) {
  setupRenderingTest(hooks)

  test('each Tab child is a tab and a panel; the first one is selected', async function (assert) {
    const scene = await renderSpec(tabs)
    const harness = new TabsHarness('root')

    assert.strictEqual(harness.element, scene.harness.find('root'))
    assert.deepEqual(harness.tabValues, ['profile', 'billing', 'team'])
    assert.deepEqual(
      harness.triggers.map(trigger => trigger.textContent?.trim()),
      ['Profile', 'Billing', 'Team'],
    )
    assert.strictEqual(harness.listLabel, 'Account')
    assert.strictEqual(harness.selected, 'profile')
    assert.strictEqual(harness.panelText, 'Profile panel')
    await a11yAudit()

    await harness.select('billing')
    assert.strictEqual(harness.selected, 'billing')
    assert.strictEqual(harness.panelText, 'Billing panel')
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
    await a11yAudit()
  })

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        ...tabs,
        root: {
          ...tabs.root,
          props: { label: 'Account', value: { $bind: '/tab' } },
          on: { change: { action: 'state.set', params: { path: '/changed', value: true } } },
        },
      },
      { state: { tab: 'billing' } },
    )
    const harness = new TabsHarness('root')

    assert.strictEqual(harness.selected, 'billing')
    await harness.select('profile')
    assert.deepEqual(scene.state, { tab: 'profile', changed: true })
    assert.strictEqual(harness.panelText, 'Profile panel')
    await a11yAudit()
  })

  test('the arrow keys move between the tabs', async function (assert) {
    await renderSpec(tabs)
    const harness = new TabsHarness('root')

    await harness.focus('profile')
    await harness.press('ArrowRight')
    assert.strictEqual(harness.focused, 'billing')
    assert.strictEqual(harness.selected, 'billing')
    await harness.press('ArrowRight')
    assert.strictEqual(harness.focused, 'profile', 'the disabled tab is not a stop')
  })

  test('a Tab can have its own value', async function (assert) {
    await renderSpec({
      root: { type: 'Tabs', props: { label: 'Views', value: 'list' }, children: ['x', 'y'] },
      x: { type: 'Tab', props: { label: 'Grid', value: 'grid' }, children: [] },
      y: { type: 'Tab', props: { label: 'List', value: 'list' }, children: [] },
    })
    const harness = new TabsHarness('root')

    assert.deepEqual(harness.tabValues, ['grid', 'list'])
    assert.strictEqual(harness.selected, 'list')
    await a11yAudit()
  })

  test('a Tab with no Tabs renders nothing', async function (assert) {
    const scene = await renderSpec({ root: { type: 'Tab', props: { label: 'Alone' } } })

    assert.false(scene.harness.has('root'))
    assert.deepEqual(scene.errors, [])
  })
})
