import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { PaginationHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Pagination', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds the page to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Pagination',
          props: { page: { $bind: '/page' }, pageCount: 10 },
          on: { change: { action: 'state.set', params: { path: '/moved', value: true } } },
        },
      },
      { state: { page: 5 } },
    )
    const pagination = new PaginationHarness('root')

    assert.strictEqual(pagination.element, scene.harness.find('root'))
    assert.deepEqual(pagination.pages, ['1', '4', '5', '6', '10'])
    assert.strictEqual(pagination.current, '5')
    assert.true(pagination.hasEllipsis)

    await pagination.goTo('6')
    assert.strictEqual(scene.state['page'], 6)
    assert.strictEqual(scene.state['moved'], true)
    assert.strictEqual(pagination.current, '6')

    await pagination.goToPrevious()
    assert.strictEqual(scene.state['page'], 5)
    await pagination.goToNext()
    assert.strictEqual(scene.state['page'], 6)
    await a11yAudit()
  })

  test('without a binding, it keeps its own page, and the ends are disabled', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Pagination', props: { pageCount: 3, label: 'Pages of orders' } },
    })
    const pagination = new PaginationHarness('root')

    assert.strictEqual(pagination.label, 'Pages of orders')
    assert.deepEqual(pagination.pages, ['1', '2', '3'])
    assert.strictEqual(pagination.current, '1')
    assert.false(pagination.hasEllipsis)
    await scene.harness.attributeOf(pagination.previous, 'aria-disabled').should.equal('true')
    await pagination.goToPrevious()
    assert.strictEqual(pagination.current, '1')

    await pagination.goTo('3')
    assert.strictEqual(pagination.current, '3')
    await scene.harness.attributeOf(pagination.next, 'aria-disabled').should.equal('true')
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })
})
