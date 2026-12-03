import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CheckboxHarness, InputHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import ExpressionsDemo from 'docs-app/examples/expressions-demo'

module('Example | expressions-demo', function (hooks) {
  setupRenderingTest(hooks)

  test('$bind writes the state, and $state, $template, $cond and repeat read it', async function () {
    await render(<template><ExpressionsDemo /></template>)
    const spec = new RenderHarness()
    await spec.text('greeting').should.equal('Hello, Ada. The plan has two tasks.')

    await new InputHarness('name').fillIn('Grace')
    await spec.text('greeting').should.include('Hello, Grace.')

    // A repeat renders its children one time for each item: $item, $index, $bindItem.
    await spec.texts('number').should.eql(['Task 0', 'Task 1'])
    await spec.texts('task').should.eql(['Write the spec', 'Ship it'])
    await spec.text('status').should.equal('In progress')

    // $cond selects the other value.
    const second = spec.findAll('task')[1]!
    await new CheckboxHarness({ within: second }).check()
    await spec.text('status').should.equal('Done')
    await new ExampleHarness().output('state').should.include('"done": true')
    await a11yAudit()
  })
})
