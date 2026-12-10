import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { BadgeHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Badge', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the text, the variant and the icon', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Badge',
          props: { text: { $template: '${/count} new' }, variant: 'secondary', icon: 'bell' },
        },
      },
      { state: { count: 3 } },
    )
    const badge = new BadgeHarness('root')

    assert.strictEqual(badge.element, scene.harness.find('root'))
    assert.strictEqual(badge.text, '3 new')
    assert.strictEqual(badge.variant, 'secondary')
    await new RenderHarness({ within: badge.element }).countOf('svg').should.be.above(0)
    assert.false(badge.isLink)
    await a11yAudit()
  })
})
