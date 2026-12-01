import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { BreadcrumbHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Breadcrumb', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the links, the separators and the current page', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Breadcrumb',
        props: {
          label: 'Path',
          items: [
            { label: 'Home', href: '/' },
            { label: 'Orders', href: '/orders' },
            { label: 'Order 1042' },
          ],
        },
      },
    })
    const breadcrumb = new BreadcrumbHarness('root')

    assert.strictEqual(breadcrumb.element, scene.harness.find('root'))
    assert.strictEqual(breadcrumb.label, 'Path')
    assert.deepEqual(breadcrumb.items, ['Home', 'Orders', 'Order 1042'])
    assert.deepEqual(breadcrumb.links, ['Home', 'Orders'])
    assert.strictEqual(breadcrumb.link('Orders').getAttribute('href'), '/orders')
    assert.strictEqual(breadcrumb.separators.length, 2)
    assert.strictEqual(breadcrumb.current, 'Order 1042')
    await a11yAudit()
  })

  test('each href passes the URL check', function (assert) {
    assert.false(
      catalog.validateProps('Breadcrumb', { items: [{ label: 'x', href: 'javascript:alert(1)' }] })
        .ok,
    )
  })
})
