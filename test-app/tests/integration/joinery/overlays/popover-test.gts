import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, PopoverHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const popover = {
  root: {
    type: 'Popover',
    props: { title: 'Dimensions', description: 'Set the size.', side: 'right', align: 'start' },
    children: ['width'],
    slots: { trigger: ['open'] },
  },
  open: { type: 'Button', props: { label: 'Size', variant: 'outline' } },
  width: { type: 'Input', props: { label: 'Width' } },
}

module('Integration | joinery | Popover', function (hooks) {
  setupRenderingTest(hooks)

  test('the Button in the trigger slot opens the popover', async function (assert) {
    const scene = await renderSpec(popover)
    const harness = new PopoverHarness('root')

    assert.false(harness.isOpen)
    assert.strictEqual(harness.trigger, new ButtonHarness('open').element)
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.title, 'Dimensions')
    assert.strictEqual(harness.description, 'Set the size.')
    assert.strictEqual(harness.side, 'right')
    assert.strictEqual(harness.align, 'start')
    assert.true(harness.content?.contains(scene.harness.find('width')))
    await a11yAudit()

    await harness.pressEscape()
    assert.false(harness.isOpen)
    // The focus goes back to the trigger.
    await scene.harness.isFocused(harness.trigger).should.be.true()
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
  })

  test('a popover with no title', async function (assert) {
    await renderSpec({ ...popover, root: { ...popover.root, props: { description: 'Sizes.' } } })
    const harness = new PopoverHarness('root')

    await harness.open()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.title, '')
    assert.strictEqual(harness.description, 'Sizes.', 'the description shows without a title')
    await a11yAudit()
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...popover,
        root: {
          ...popover.root,
          props: { title: 'Dimensions', open: { $bind: '/sizing' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { sizing: true } },
    )
    const harness = new PopoverHarness('root')

    assert.true(harness.isOpen, 'the state opens the popover')
    await harness.pressOutside()
    assert.deepEqual(scene.state, { sizing: false, seen: true })
    await a11yAudit()
  })
})
