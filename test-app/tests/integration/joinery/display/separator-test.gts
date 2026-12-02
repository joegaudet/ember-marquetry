import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { SeparatorHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Separator', function (hooks) {
  setupRenderingTest(hooks)

  test('it is decorative by default', async function (assert) {
    await renderSpec({ root: { type: 'Separator' } })
    const separator = new SeparatorHarness('root')

    assert.true(separator.isDecorative)
    assert.strictEqual(separator.orientation, 'horizontal')
    await a11yAudit()
  })

  test('a separator that is not decorative has the role and the orientation', async function (assert) {
    await renderSpec({
      root: { type: 'Stack', props: { direction: 'row' }, children: ['line'] },
      line: { type: 'Separator', props: { orientation: 'vertical', decorative: false } },
    })
    const separator = new SeparatorHarness('line')

    assert.false(separator.isDecorative)
    assert.strictEqual(separator.role, 'separator')
    assert.strictEqual(separator.orientation, 'vertical')
    await a11yAudit()
  })
})
