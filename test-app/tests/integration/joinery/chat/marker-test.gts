import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { MarkerHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Marker', function (hooks) {
  setupRenderingTest(hooks)

  test('a note with an icon', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Marker', props: { text: 'Ada joined', icon: 'user', variant: 'separator' } },
    })
    const marker = new MarkerHarness('root')

    assert.strictEqual(marker.element, scene.harness.find('root'))
    assert.strictEqual(marker.text, 'Ada joined')
    assert.strictEqual(marker.variant, 'separator')
    assert.true(marker.hasIcon)
    assert.false(marker.isStatus)
    await a11yAudit()
  })

  test('a status shows a spinner and has the status role', async function (assert) {
    await renderSpec({ root: { type: 'Marker', props: { text: 'Thinking', status: true } } })
    const marker = new MarkerHarness('root')

    assert.true(marker.isStatus)
    assert.strictEqual(marker.variant, 'default')
    await new RenderHarness({ within: marker.icon })
      .countOf('[data-slot="spinner"]')
      .should.be.above(0)
    await a11yAudit()
  })
})
