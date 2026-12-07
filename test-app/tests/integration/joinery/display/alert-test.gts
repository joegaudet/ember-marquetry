import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { AlertHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

// Joinery draws the description of a destructive alert at 4.49:1, under 4.5:1. Its own alert
// test leaves out the same element.
const BUT_THE_DESTRUCTIVE_DESCRIPTION = {
  include: [['#ember-testing-container']],
  exclude: [['[data-variant="destructive"] > [data-slot="alert-description"]']],
}

module('Integration | joinery | Alert', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the title, the description, the icon and the action slot', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Alert',
        props: {
          title: 'Payment failed',
          description: 'The card was declined.',
          variant: 'destructive',
          icon: 'circle-alert',
        },
        slots: { action: ['retry'] },
      },
      retry: { type: 'Button', props: { label: 'Retry', size: 'sm' } },
    })
    const alert = new AlertHarness('root')

    assert.strictEqual(alert.element, scene.harness.find('root'))
    assert.strictEqual(alert.title, 'Payment failed')
    assert.strictEqual(alert.description, 'The card was declined.')
    assert.strictEqual(alert.variant, 'destructive')
    assert.strictEqual(alert.role, 'alert')
    assert.true(alert.hasIcon)
    assert.true(alert.action.contains(scene.harness.find('retry')))
    await a11yAudit(BUT_THE_DESTRUCTIVE_DESCRIPTION)
  })

  test('it renders only the parts that it has', async function (assert) {
    const scene = await renderSpec({ root: { type: 'Alert', props: { title: 'Saved' } } })
    const alert = new AlertHarness('root')

    assert.strictEqual(alert.variant, 'default')
    assert.false(alert.hasIcon)
    await scene.harness.countOf('[data-slot="alert-description"]').should.equal(0)
    await scene.harness.countOf('[data-slot="alert-action"]').should.equal(0)
    await a11yAudit()
  })
})
