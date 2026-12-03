import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { FormHarness } from '@ember-formwright/test-support'
import {
  CheckboxFieldHarness,
  InputFieldHarness,
  NumberFieldHarness,
} from '@ember-joinery/formwright/test-support'
import { FieldsetHarness } from '@ember-marquetry/formwright/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import FormsSignup from 'docs-app/examples/forms-signup'

module('Example | forms-signup', function (hooks) {
  setupRenderingTest(hooks)

  test('a recorded form checks the data, then its submit runs the action', async function () {
    await render(<template><FormsSignup /></template>)
    const example = new ExampleHarness()
    const spec = new RenderHarness()
    await example.play()
    await spec.read('fallbacks').should.eql([])
    await new FieldsetHarness('account').read('legend').should.equal('Account')

    // A submit with errors does not run the action.
    const form = new FormHarness('signup')
    await form.submit()
    await spec.text('email').should.include('This is required')
    await example.output('log').should.equal('')

    await form.field('name', InputFieldHarness).fillIn('Ada')
    await form.field('email', InputFieldHarness).fillIn('ada@example.com')
    await form.field('age', NumberFieldHarness).fillIn(36)
    await form.field('terms', CheckboxFieldHarness).check()
    await form.submit()
    await example.output('log').should.equal('Made the account of ada@example.com')
    await a11yAudit()
  })
})
