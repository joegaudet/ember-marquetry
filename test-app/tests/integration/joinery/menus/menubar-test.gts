import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { MenubarHarness, pressKey } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const menus = [
  {
    label: 'File',
    groups: [
      { items: [{ label: 'New tab', value: 'new-tab', shortcut: '⌘T' }] },
      { items: [{ label: 'Print', value: 'print' }] },
    ],
  },
  {
    label: 'Edit',
    groups: [
      {
        items: [
          { label: 'Undo', value: 'undo' },
          { label: 'Redo', value: 'redo' },
        ],
      },
    ],
  },
]

const bar = {
  root: {
    type: 'Menubar',
    props: { menus, selected: { $bind: '/command' } },
    on: {
      select: { action: 'state.set', params: { path: '/ran', value: { $state: '/command' } } },
    },
  },
}

module('Integration | joinery | Menubar', function (hooks) {
  setupRenderingTest(hooks)

  test('each menu opens from its trigger; a selection writes the value', async function (assert) {
    const scene = await renderSpec(bar)
    const harness = new MenubarHarness('root')

    assert.strictEqual(harness.element, scene.harness.find('root'))
    assert.deepEqual(harness.menus, ['File', 'Edit'])
    await a11yAudit()

    const file = harness.menu('File')
    await file.open()
    assert.deepEqual(file.items, ['New tab', 'Print'])
    assert.strictEqual(file.separators, 1)
    await a11yAudit()

    await harness.menu('Edit').open()
    await harness.menu('Edit').select('Redo')
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, { command: 'redo', ran: 'redo' })
  })

  test('the arrow keys move between the menus', async function (assert) {
    const scene = await renderSpec({ root: { type: 'Menubar', props: { menus } } })
    const harness = new MenubarHarness('root')

    await harness.menu('File').openWithKeyboard()
    assert.strictEqual(harness.openMenu, 'File')
    await pressKey('ArrowRight')
    assert.strictEqual(harness.openMenu, 'Edit')
    await pressKey('Escape')
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
    await a11yAudit()
  })
})
