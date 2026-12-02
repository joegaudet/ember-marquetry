import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { BadgeHarness, CheckboxHarness, InputHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import ExpressionsDemo from 'docs-app/examples/expressions-demo'

module('Example | expressions-demo', function (hooks) {
  setupRenderingTest(hooks)

  test('$bind writes the state, and $state, $template, $cond and repeat read it', async function (assert) {
    await render(<template><ExpressionsDemo /></template>)
    const spec = new RenderHarness()
    assert.dom(spec.find('greeting')).hasText('Hello, Ada. The plan has two tasks.')

    await new InputHarness('name').fillIn('Grace')
    assert.dom(spec.find('greeting')).includesText('Hello, Grace.')

    // A repeat renders its children one time for each item: $item, $index, $bindItem.
    assert.deepEqual(
      spec.findAll('number').map(number => number.textContent?.trim()),
      ['Task 0', 'Task 1'],
    )
    assert.strictEqual(spec.findAll('task').length, 2)
    const [first, second] = spec.findAll('task')
    assert.dom(first).includesText('Write the spec')
    assert.dom(second).includesText('Ship it')
    assert.strictEqual(new BadgeHarness('status').text, 'In progress')

    await new CheckboxHarness({ within: second }).check()
    assert.strictEqual(new BadgeHarness('status').text, 'Done', '$cond selects the other value')
    assert.dom('[data-test-state]').includesText('"done": true')
    await a11yAudit()
  })
})
