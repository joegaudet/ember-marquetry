import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness } from '@ember-joinery/test-support'
import { ConfirmHarness, RenderHarness } from '@ember-marquetry/test-support'
import ActionsDemo from 'docs-app/examples/actions-demo'

module('Example | actions-demo', function (hooks) {
  setupRenderingTest(hooks)

  test('state actions change the state, and a catalog action asks first', async function () {
    await render(<template><ActionsDemo /></template>)
    const example = new ExampleHarness()
    const spec = new RenderHarness()
    await spec.texts('item').should.have.length(1)

    // state.push adds an item, and state.remove removes the first item.
    await new ButtonHarness('add').click()
    await spec.texts('item').should.have.length(2)
    await new ButtonHarness('remove').click()
    await spec.texts('item').should.have.length(1)

    // confirm opens a dialog first.
    await new ButtonHarness('save').click()
    const dialog = new ConfirmHarness()
    await dialog.should.not.be.absent()
    await dialog.read('title').should.equal('Save the list?')
    await a11yAudit()

    // A refused confirm stops the action.
    await dialog.cancel()
    await example.output('log').should.equal('')
    await new ButtonHarness('save').click()
    await new ConfirmHarness().confirm()
    await example.output('log').should.equal('saveList: saved 1 item')
    await a11yAudit()
  })
})
