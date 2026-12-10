import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ItemHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Item', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the icon, the title, the description and the actions', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Item',
        props: {
          title: 'Two-factor login',
          description: 'Ask for a code at each login.',
          icon: 'lock',
          variant: 'outline',
          size: 'sm',
        },
        slots: { actions: ['enable'] },
      },
      enable: { type: 'Button', props: { label: 'Enable', size: 'sm' } },
    })
    const item = new ItemHarness('root')

    assert.strictEqual(item.element, scene.harness.find('root'))
    assert.strictEqual(item.title, 'Two-factor login')
    assert.strictEqual(item.description, 'Ask for a code at each login.')
    assert.strictEqual(item.variant, 'outline')
    assert.strictEqual(item.size, 'sm')
    assert.strictEqual(item.mediaVariant, 'icon')
    assert.true(item.actions.contains(scene.harness.find('enable')))
    await a11yAudit()
  })

  test('it renders only the parts that it has', async function () {
    const scene = await renderSpec({ root: { type: 'Item', props: { title: 'Plain' } } })

    await scene.harness.countOf('[data-slot="item-media"]').should.equal(0)
    await scene.harness.countOf('[data-slot="item-description"]').should.equal(0)
    await scene.harness.countOf('[data-slot="item-actions"]').should.equal(0)
    await a11yAudit()
  })
})
