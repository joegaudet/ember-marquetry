import { module, test } from 'qunit'
import { visit } from '@ember/test-helpers'
import { setupApplicationTest } from 'ember-qunit'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { FormHarness } from '@ember-formwright/test-support'
import { InputFieldHarness } from '@ember-joinery/formwright/test-support'
import { TableHarness } from '@ember-joinery/test-support'
import { DashboardPageHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'

module('Acceptance | smoke', function (hooks) {
  setupApplicationTest(hooks)

  test('the recorded streams build a dashboard and a form', async function (assert) {
    // The replay is a test waiter, so `visit` returns when the two streams are done.
    await visit('/')

    assert.dom('h1').hasText('Marquetry in a classic app')
    const harness = new RenderHarness()
    assert.deepEqual(harness.skeletons, [], 'every element arrived')
    assert.deepEqual(harness.fallbacks, [], 'every element is in the catalog')

    const page = new DashboardPageHarness('page')
    assert.strictEqual(page.title, 'Weekly sales')
    assert.strictEqual(new TableHarness('table').rows.length, 7, 'one row for each day')

    const form = new FormHarness('signup')
    assert.dom(form.element).exists()
    assert.strictEqual(form.field('email', InputFieldHarness).label, 'Email')

    await a11yAudit()
  })
})
