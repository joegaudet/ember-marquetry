import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ContextMenuHarness, pressKey } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const groups = [
  {
    items: [
      { label: 'Back', value: 'back', shortcut: '⌘[' },
      { label: 'Forward', value: 'forward', disabled: true },
      { label: 'Reload', value: 'reload', icon: 'refresh-cw' },
    ],
  },
]

const menu = {
  root: {
    type: 'ContextMenu',
    props: { groups, selected: { $bind: '/command' } },
    children: ['area'],
    on: {
      select: { action: 'state.set', params: { path: '/ran', value: { $state: '/command' } } },
    },
  },
  area: { type: 'Text', props: { text: 'Right click here' } },
}

module('Integration | joinery | ContextMenu', function (hooks) {
  setupRenderingTest(hooks)

  test('a right click on the children opens the menu; a selection writes the value', async function (assert) {
    const scene = await renderSpec(menu)
    const harness = new ContextMenuHarness('root')

    assert.true(harness.trigger.contains(scene.harness.find('area')))
    assert.false(harness.isOpen)
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.deepEqual(harness.items, ['Back', 'Forward', 'Reload'])
    assert.true(harness.isDisabled('Forward'))
    await a11yAudit()

    await harness.select('Reload')
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, { command: 'reload', ran: 'reload' })
  })

  test('the keyboard selects an item, and the menu starts openChange', async function (assert) {
    const scene = await renderSpec({
      ...menu,
      root: {
        ...menu.root,
        props: { groups },
        on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
      },
    })
    const harness = new ContextMenuHarness('root')

    await harness.open()
    await pressKey('ArrowDown')
    assert.strictEqual(harness.highlighted, 'Back')
    await pressKey('Escape')
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, { seen: true }, 'with no binding, only the action writes')
    await a11yAudit()
  })
})
