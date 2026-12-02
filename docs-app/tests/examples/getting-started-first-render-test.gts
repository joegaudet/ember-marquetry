import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, CheckboxHarness, InputHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import FirstRender from 'docs-app/examples/getting-started-first-render'

module('Example | getting-started-first-render', function (hooks) {
  setupRenderingTest(hooks)

  test('the recording builds a form, and its button runs the action', async function (assert) {
    await render(<template><FirstRender /></template>)
    const spec = new RenderHarness()
    assert.false(spec.has('card'), 'nothing renders before the stream')

    await click('[data-test-play]')
    assert.true(spec.has('card'), 'the card arrived')
    assert.deepEqual(spec.fallbacks, [], 'each element is valid')

    const create = new ButtonHarness('create')
    assert.true(create.isDisabled, 'the terms are not accepted yet')
    await new InputHarness('name').fillIn('Ada')
    await new InputHarness('email').fillIn('ada@example.com')
    await new CheckboxHarness('terms').check()
    assert.false(create.isDisabled, '$cond reads the new state')

    await create.click()
    assert.dom('[data-test-result]').hasText('createAccount: Ada, ada@example.com, free')
    await a11yAudit()
  })
})
