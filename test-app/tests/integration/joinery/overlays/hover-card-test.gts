import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, HoverCardHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const card = {
  root: {
    type: 'HoverCard',
    props: { openDelay: 10, closeDelay: 10 },
    children: ['about'],
    slots: { trigger: ['name'] },
  },
  name: { type: 'Button', props: { label: '@ada', variant: 'link' } },
  about: { type: 'Text', props: { text: 'Ada wrote the first program.' } },
}

module('Integration | joinery | HoverCard', function (hooks) {
  setupRenderingTest(hooks)

  test('the pointer on the trigger shows the card', async function (assert) {
    const scene = await renderSpec(card)
    const harness = new HoverCardHarness('root')

    assert.strictEqual(harness.trigger, new ButtonHarness('name').element)
    assert.false(harness.isOpen)
    await a11yAudit()

    await harness.hover()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.text, 'Ada wrote the first program.')
    await a11yAudit()

    await harness.unhover()
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...card,
        root: {
          ...card.root,
          props: { open: { $bind: '/card' }, side: 'top' },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { card: true } },
    )
    const harness = new HoverCardHarness('root')

    assert.true(harness.isOpen, 'the state opens the card')
    assert.strictEqual(harness.side, 'top')
    await harness.pressEscape()
    assert.deepEqual(scene.state, { card: false, seen: true })
    await a11yAudit()
  })
})
