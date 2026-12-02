import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { AccordionHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const accordion = {
  root: { type: 'Accordion', props: {}, children: ['shipping', 'returns', 'support'] },
  shipping: { type: 'AccordionItem', props: { title: 'Shipping' }, children: ['a'] },
  returns: { type: 'AccordionItem', props: { title: 'Returns' }, children: ['b'] },
  support: { type: 'AccordionItem', props: { title: 'Support', disabled: true }, children: ['c'] },
  a: { type: 'Text', props: { text: 'Ships in 2 days.' } },
  b: { type: 'Text', props: { text: 'Return in 30 days.' } },
  c: { type: 'Text', props: { text: 'Call us.' } },
}

module('Integration | joinery | Accordion', function (hooks) {
  setupRenderingTest(hooks)

  test('each AccordionItem child is an item; one opens at a time', async function (assert) {
    const scene = await renderSpec(accordion)
    const harness = new AccordionHarness('root')

    assert.strictEqual(harness.element, scene.harness.find('root'))
    assert.deepEqual(harness.itemValues, ['shipping', 'returns', 'support'])
    assert.deepEqual(harness.titles, ['Shipping', 'Returns', 'Support'])
    assert.deepEqual(harness.openValues, [])
    assert.true(harness.isDisabled('support'))
    await a11yAudit()

    await harness.open('shipping')
    assert.strictEqual(harness.text('shipping'), 'Ships in 2 days.')
    await harness.open('returns')
    assert.deepEqual(harness.openValues, ['returns'])
    await harness.close('returns')
    assert.deepEqual(harness.openValues, [], 'a single accordion can close its open item')
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
    await a11yAudit()
  })

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        ...accordion,
        root: {
          ...accordion.root,
          props: { value: { $bind: '/open' } },
          on: { change: { action: 'state.set', params: { path: '/changed', value: true } } },
        },
      },
      { state: { open: 'returns' } },
    )
    const harness = new AccordionHarness('root')

    assert.deepEqual(harness.openValues, ['returns'], 'the state opens the item')
    await harness.open('shipping')
    assert.deepEqual(scene.state, { open: 'shipping', changed: true })
    await a11yAudit()
  })

  test('a multiple accordion opens more than one item', async function (assert) {
    const scene = await renderSpec(
      {
        ...accordion,
        root: { ...accordion.root, props: { type: 'multiple', value: { $bind: '/open' } } },
      },
      { state: { open: ['shipping'] } },
    )
    const harness = new AccordionHarness('root')

    assert.deepEqual(harness.openValues, ['shipping'])
    await harness.open('returns')
    assert.deepEqual(harness.openValues, ['shipping', 'returns'])
    assert.deepEqual(scene.state['open'], ['shipping', 'returns'])
    await a11yAudit()
  })

  test('the arrow keys move between the triggers', async function (assert) {
    await renderSpec(accordion)
    const harness = new AccordionHarness('root')

    await harness.focus('shipping')
    await harness.press('ArrowDown')
    assert.strictEqual(harness.focused, 'returns')
    await harness.press('ArrowDown')
    assert.strictEqual(harness.focused, 'shipping', 'the disabled item is not a stop')
    await a11yAudit()
  })

  test('an AccordionItem with no Accordion renders nothing', async function (assert) {
    const scene = await renderSpec({ root: { type: 'AccordionItem', props: { title: 'Alone' } } })

    assert.false(scene.harness.has('root'))
    assert.deepEqual(scene.errors, [])
  })
})
