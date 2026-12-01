import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CardHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Card', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the title, the description, the content and the slots', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Card',
        props: { title: 'Revenue', description: 'This month', size: 'sm' },
        children: ['value'],
        slots: { action: ['more'], footer: ['note'] },
      },
      value: { type: 'Text', props: { text: '$12,400' } },
      more: { type: 'Button', props: { label: 'More', variant: 'link' } },
      note: { type: 'Text', props: { text: 'Up 4%' } },
    })
    const card = new CardHarness('root')

    assert.strictEqual(card.element, scene.harness.find('root'))
    assert.strictEqual(card.title, 'Revenue')
    assert.strictEqual(card.description, 'This month')
    assert.strictEqual(card.size, 'sm')
    assert.dom(card.content).hasText('$12,400')
    assert.true(card.action.contains(scene.harness.find('more')))
    assert.dom(card.footer).hasText('Up 4%')
    await a11yAudit()
  })

  test('it renders no header and no footer when they are empty', async function (assert) {
    await renderSpec({
      root: { type: 'Card', children: ['value'] },
      value: { type: 'Text', props: { text: 'Only content' } },
    })
    const card = new CardHarness('root')

    assert.dom(card.content).hasText('Only content')
    assert.dom('[data-slot="card-header"]', card.element).doesNotExist()
    assert.dom('[data-slot="card-footer"]', card.element).doesNotExist()
    await a11yAudit()
  })
})
