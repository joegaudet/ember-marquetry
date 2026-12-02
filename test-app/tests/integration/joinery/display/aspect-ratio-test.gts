import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { AspectRatioHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | AspectRatio', function (hooks) {
  setupRenderingTest(hooks)

  test('it keeps the ratio and renders its children', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'AspectRatio', props: { ratio: 2 }, children: ['note'] },
      note: { type: 'Text', props: { text: 'A wide box' } },
    })
    const box = new AspectRatioHarness('root')

    assert.strictEqual(Math.round(box.ratio * 100) / 100, 2)
    assert.true(box.element.contains(scene.harness.find('note')))
    await a11yAudit()
  })

  test('the ratio is a positive number', function (assert) {
    assert.false(catalog.validateProps('AspectRatio', { ratio: 0 }).ok)
    assert.true(catalog.validateProps('AspectRatio', { ratio: 16 / 9 }).ok)
  })
})
