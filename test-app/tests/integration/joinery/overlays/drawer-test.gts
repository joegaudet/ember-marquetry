import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, DrawerHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const drawer = {
  root: {
    type: 'Drawer',
    props: { title: 'Move goal', description: 'Set your daily goal.' },
    children: ['body'],
    slots: { trigger: ['open'], footer: ['done'] },
  },
  open: { type: 'Button', props: { label: 'Open drawer' } },
  body: { type: 'Text', props: { text: '350 calories' } },
  done: { type: 'Button', props: { label: 'Done' } },
}

module('Integration | joinery | Drawer', function (hooks) {
  setupRenderingTest(hooks)

  test('the Button in the trigger slot opens the drawer from the bottom', async function (assert) {
    const scene = await renderSpec(drawer)
    const harness = new DrawerHarness('root')

    assert.false(harness.isOpen)
    assert.strictEqual(harness.trigger, new ButtonHarness('open').element)
    await a11yAudit()

    await harness.open()
    await harness.afterOpening()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.direction, 'bottom')
    assert.strictEqual(harness.label, 'Move goal')
    assert.strictEqual(harness.descriptionText, 'Set your daily goal.')
    assert.true(harness.content?.contains(scene.harness.find('body')))
    assert.true(harness.content?.contains(scene.harness.find('done')))
    await a11yAudit()

    await harness.pressEscape()
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...drawer,
        root: {
          ...drawer.root,
          props: { title: 'Move goal', direction: 'right', open: { $bind: '/goal' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { goal: true } },
    )
    const harness = new DrawerHarness('root')

    assert.true(harness.isOpen, 'the state opens the drawer')
    assert.strictEqual(harness.direction, 'right')
    await harness.afterOpening()
    await harness.pressEscape()
    assert.deepEqual(scene.state, { goal: false, seen: true })
    await a11yAudit()
  })
})
