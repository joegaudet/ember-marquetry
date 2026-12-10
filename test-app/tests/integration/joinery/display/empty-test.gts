import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { EmptyHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Empty', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the icon, the title, the description and the content', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Empty',
        props: { title: 'No orders', description: 'Orders show here.', icon: 'package' },
        children: ['create'],
      },
      create: { type: 'Button', props: { label: 'Create an order' } },
    })
    const empty = new EmptyHarness('root')

    assert.strictEqual(empty.element, scene.harness.find('root'))
    assert.strictEqual(empty.title, 'No orders')
    assert.strictEqual(empty.description, 'Orders show here.')
    assert.strictEqual(empty.mediaVariant, 'icon')
    assert.true(empty.content.contains(scene.harness.find('create')))
    await a11yAudit()
  })

  test('without an icon and children, it renders only the header', async function () {
    const scene = await renderSpec({ root: { type: 'Empty', props: { title: 'Nothing here' } } })

    await scene.harness.countOf('[data-slot="empty-icon"]').should.equal(0)
    await scene.harness.countOf('[data-slot="empty-content"]').should.equal(0)
    await a11yAudit()
  })
})
