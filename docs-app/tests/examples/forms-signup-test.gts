import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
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

  test('a recorded form checks the data, then its submit runs the action', async function (assert) {
    await render(<template><FormsSignup /></template>)
    await click('[data-test-play]')
    assert.deepEqual(new RenderHarness().fallbacks, [])
    assert.strictEqual(new FieldsetHarness('account').legend, 'Account')

    const form = new FormHarness('signup')
    await form.submit()
    assert.deepEqual(form.field('email', InputFieldHarness).errors, ['This is required'])
    assert.dom('[data-test-log]').hasNoText('a submit with errors does not run the action')

    await form.field('name', InputFieldHarness).fillIn('Ada')
    await form.field('email', InputFieldHarness).fillIn('ada@example.com')
    await form.field('age', NumberFieldHarness).fillIn(36)
    await form.field('terms', CheckboxFieldHarness).check()
    await form.submit()
    assert.dom('[data-test-log]').hasText('Made the account of ada@example.com')
    await a11yAudit()
  })
})
