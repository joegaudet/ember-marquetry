import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, DropdownMenuHarness, pressKey } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const groups = [
  {
    label: 'My account',
    items: [
      { label: 'Profile', value: 'profile', icon: 'user', shortcut: '⇧⌘P' },
      { label: 'Billing', value: 'billing', disabled: true },
      { label: 'Settings', value: 'settings' },
    ],
  },
  { items: [{ label: 'Log out', value: 'logout', variant: 'destructive' }] },
]

const menu = {
  root: {
    type: 'DropdownMenu',
    props: { groups, selected: { $bind: '/choice' } },
    slots: { trigger: ['open'] },
    on: {
      select: { action: 'state.set', params: { path: '/last', value: { $state: '/choice' } } },
    },
  },
  open: { type: 'Button', props: { label: 'Account', variant: 'outline' } },
}

module('Integration | joinery | DropdownMenu', function (hooks) {
  setupRenderingTest(hooks)

  test('the trigger opens the menu; a selection writes the value, then starts select', async function (assert) {
    const scene = await renderSpec(menu)
    const harness = new DropdownMenuHarness('root')

    assert.strictEqual(harness.trigger, new ButtonHarness('open').element)
    assert.false(harness.isOpen)
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.deepEqual(harness.items, ['Profile', 'Billing', 'Settings', 'Log out'])
    assert.deepEqual(harness.labels, ['My account'])
    assert.strictEqual(harness.separators, 1, 'a separator between two groups')
    assert.strictEqual(harness.shortcut('Profile'), '⇧⌘P')
    assert.true(harness.isDisabled('Billing'))
    assert.strictEqual(harness.variant('Log out'), 'destructive')
    await a11yAudit()

    await harness.select('Settings')
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, { choice: 'settings', last: 'settings' })
  })

  test('the keyboard moves to an item and selects it', async function (assert) {
    const scene = await renderSpec(menu)
    const harness = new DropdownMenuHarness('root')

    await harness.openWithKeyboard('ArrowDown')
    assert.strictEqual(harness.highlighted, 'Profile')
    await pressKey('ArrowDown')
    assert.strictEqual(harness.highlighted, 'Settings', 'the disabled item is not a stop')
    await pressKey('Enter')
    assert.strictEqual(scene.state['choice'], 'settings')
    await scene.harness.isFocused(harness.trigger).should.be.true()
    await a11yAudit()
  })

  test('without a binding, select has the value as its detail', async function (assert) {
    const scene = await renderSpec(
      {
        ...menu,
        root: {
          type: 'DropdownMenu',
          props: { groups, open: { $bind: '/open' } },
          slots: { trigger: ['open'] },
          on: {
            select: { action: 'state.set', params: { path: '/picked', value: true } },
            openChange: { action: 'state.set', params: { path: '/seen', value: true } },
          },
        },
      },
      { state: { open: true } },
    )
    const harness = new DropdownMenuHarness('root')

    assert.true(harness.isOpen, 'the state opens the menu')
    await harness.select('Profile')
    assert.deepEqual(scene.state, { open: false, picked: true, seen: true })
    const select = scene.events.find(event => event.event === 'select')
    assert.strictEqual(select?.detail, 'profile')
    await a11yAudit()
  })
})
