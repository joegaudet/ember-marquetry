import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { TableHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Table', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders columns and rows from the state', async function (assert) {
    await renderSpec(
      {
        root: {
          type: 'Table',
          props: {
            caption: 'Orders',
            columns: [
              { key: 'id', label: 'Order' },
              { key: 'total', label: 'Total', align: 'end' },
              { key: 'paid', label: 'Paid' },
            ],
            rows: { $state: '/orders' },
          },
        },
      },
      {
        state: {
          orders: [
            { id: 'A1', total: 40, paid: true },
            { id: '<b>A2</b>', total: 12.5, paid: null, extra: 'not shown' },
          ],
        },
      },
    )
    const table = new TableHarness('root')

    assert.strictEqual(table.caption, 'Orders')
    assert.deepEqual(table.columns, ['Order', 'Total', 'Paid'])
    assert.deepEqual(table.rows, [
      ['A1', '40', 'true'],
      ['<b>A2</b>', '12.5', ''],
    ])
    assert.dom(table.cell(0, 'Total')).hasAttribute('data-align', 'end')
    assert.dom('b', table.element).doesNotExist('a cell is text, not HTML')
    await a11yAudit()
  })

  test('rows that are not objects of plain values show the fallback', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Table',
        props: { columns: [{ key: 'id', label: 'Order' }], rows: [{ id: { nested: true } }] },
      },
    })

    assert.deepEqual(scene.harness.fallbacks, ['root'])
  })
})
