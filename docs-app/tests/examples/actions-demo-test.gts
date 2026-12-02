import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness } from '@ember-joinery/test-support'
import { ConfirmHarness, RenderHarness } from '@ember-marquetry/test-support'
import ActionsDemo from 'docs-app/examples/actions-demo'

module('Example | actions-demo', function (hooks) {
  setupRenderingTest(hooks)

  test('state actions change the state, and a catalog action asks first', async function (assert) {
    await render(<template><ActionsDemo /></template>)
    const spec = new RenderHarness()
    assert.strictEqual(spec.findAll('item').length, 1)

    await new ButtonHarness('add').click()
    assert.strictEqual(spec.findAll('item').length, 2, 'state.push added an item')
    await new ButtonHarness('remove').click()
    assert.strictEqual(spec.findAll('item').length, 1, 'state.remove removed the first item')

    await new ButtonHarness('save').click()
    const dialog = new ConfirmHarness()
    assert.true(dialog.isOpen, 'confirm opens a dialog first')
    assert.strictEqual(dialog.title, 'Save the list?')
    await a11yAudit()

    await dialog.cancel()
    assert.dom('[data-test-log]').hasNoText('a refused confirm stops the action')
    await new ButtonHarness('save').click()
    await new ConfirmHarness().confirm()
    assert.dom('[data-test-log]').hasText('saveList: saved 1 item')
    await a11yAudit()
  })
})
