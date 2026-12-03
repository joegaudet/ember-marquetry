import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, CheckboxHarness, InputHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import FirstRender from 'docs-app/examples/getting-started-first-render'

module('Example | getting-started-first-render', function (hooks) {
  setupRenderingTest(hooks)

  test('the recording builds a form, and its button runs the action', async function () {
    await render(<template><FirstRender /></template>)
    const example = new ExampleHarness()
    const spec = new RenderHarness()
    // Nothing renders before the stream.
    await spec.read('has', 'card').should.be.false()

    await example.play()
    await spec.read('has', 'card').should.be.true()
    await spec.read('fallbacks').should.eql([])

    // The terms are not accepted yet.
    await spec.isDisabled('create').should.be.true()
    await new InputHarness('name').fillIn('Ada')
    await new InputHarness('email').fillIn('ada@example.com')
    await new CheckboxHarness('terms').check()
    // $cond reads the new state.
    await spec.isDisabled('create').should.be.false()

    await new ButtonHarness('create').click()
    await example.output('result').should.equal('createAccount: Ada, ada@example.com, free')
    await a11yAudit()
  })
})
