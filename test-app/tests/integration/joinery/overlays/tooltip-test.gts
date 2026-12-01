import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, TooltipHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const tooltip = {
  root: {
    type: 'Tooltip',
    props: { text: 'Add to library', side: 'bottom' },
    slots: { trigger: ['add'] },
  },
  add: { type: 'Button', props: { label: 'Add', icon: 'plus', size: 'icon' } },
}

module('Integration | joinery | Tooltip', function (hooks) {
  setupRenderingTest(hooks)

  test('the pointer and the focus on the trigger show the text', async function (assert) {
    const scene = await renderSpec(tooltip)
    const harness = new TooltipHarness('root')

    assert.strictEqual(harness.trigger, new ButtonHarness('add').element)
    assert.false(harness.isOpen)
    await a11yAudit()

    await harness.hover()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.text, 'Add to library')
    assert.strictEqual(harness.description, 'Add to library', 'the text describes the trigger')
    assert.strictEqual(harness.side, 'bottom')
    await a11yAudit()
    await harness.unhover()
    assert.false(harness.isOpen)

    await harness.focus()
    assert.true(harness.isOpen)
    await harness.pressEscape()
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...tooltip,
        root: {
          ...tooltip.root,
          props: { text: 'Add to library', open: { $bind: '/tip' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { tip: false } },
    )
    const harness = new TooltipHarness('root')

    await harness.hover()
    assert.true(harness.isOpen)
    assert.deepEqual(scene.state, { tip: true, seen: true })
    await a11yAudit()
  })
})
