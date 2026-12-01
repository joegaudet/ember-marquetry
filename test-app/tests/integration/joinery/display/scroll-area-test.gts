import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ScrollAreaHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const lines = Array.from({ length: 30 }, (_, index) => `line${index}`)

module('Integration | joinery | ScrollArea', function (hooks) {
  setupRenderingTest(hooks)

  test('it limits its height and scrolls its children', async function (assert) {
    const elements: Record<
      string,
      { type: string; props?: Record<string, unknown>; children?: string[] }
    > = {
      root: { type: 'ScrollArea', props: { height: 120 }, children: lines },
    }
    for (const line of lines) elements[line] = { type: 'Text', props: { text: line } }
    const scene = await renderSpec(elements)
    const area = new ScrollAreaHarness('root')

    assert.true(area.element.contains(scene.harness.find('line29')))
    assert.strictEqual(area.element.offsetHeight, 120)
    assert.true(area.maxScrollTop > 0)
    await area.scrollTo({ top: 40 })
    assert.strictEqual(area.scrollTop, 40)
    await a11yAudit()
  })
})
