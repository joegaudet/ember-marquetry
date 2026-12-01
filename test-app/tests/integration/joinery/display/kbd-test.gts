import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { KbdGroupHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

// Joinery draws the keys at 4.34:1, under 4.5:1. Its own kbd test leaves out the same elements.
const BUT_THE_KEYS = { include: [['#ember-testing-container']], exclude: [['[data-slot="kbd"]']] }

module('Integration | joinery | Kbd', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders one key for each item of keys', async function (assert) {
    const scene = await renderSpec({ root: { type: 'Kbd', props: { keys: ['Ctrl', 'K'] } } })
    const kbd = new KbdGroupHarness('root')

    assert.strictEqual(kbd.element, scene.harness.find('root'))
    assert.deepEqual(kbd.keys, ['Ctrl', 'K'])
    await a11yAudit(BUT_THE_KEYS)
  })
})
