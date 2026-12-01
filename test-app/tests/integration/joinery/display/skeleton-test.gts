import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { SkeletonHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Skeleton', function (hooks) {
  setupRenderingTest(hooks)

  test('it has the size from its props', async function (assert) {
    await renderSpec({
      root: { type: 'Stack', props: { align: 'start' }, children: ['line', 'dot'] },
      line: { type: 'Skeleton', props: { width: 120, height: 16 } },
      dot: { type: 'Skeleton', props: { width: 40, height: 40, shape: 'circle' } },
    })
    const line = new SkeletonHarness('line')
    const dot = new SkeletonHarness('dot')

    assert.strictEqual(line.width, 120)
    assert.strictEqual(line.height, 16)
    assert.strictEqual(dot.width, 40)
    assert.strictEqual(dot.element.getAttribute('data-shape'), 'circle')
    assert.strictEqual(getComputedStyle(dot.element).borderRadius, '9999px')
    await a11yAudit()
  })

  test('the size is a number of pixels, not CSS', function (assert) {
    assert.false(catalog.validateProps('Skeleton', { width: '10px; color: red' }).ok)
    assert.false(catalog.validateProps('Skeleton', { height: -4 }).ok)
  })
})
