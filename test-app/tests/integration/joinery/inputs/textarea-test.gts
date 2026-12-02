import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { FieldHarness, TextareaHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Textarea', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Textarea',
          props: {
            label: 'Notes',
            value: { $bind: '/notes' },
            placeholder: 'Add a note',
            rows: 6,
            description: 'Only you see it.',
          },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { notes: 'First' } },
    )
    const textarea = new TextareaHarness('root')

    assert.strictEqual(new FieldHarness('root').element, scene.harness.find('root'))
    assert.strictEqual(textarea.label, 'Notes')
    assert.strictEqual(textarea.value, 'First')
    assert.strictEqual(textarea.placeholder, 'Add a note')
    assert.strictEqual(textarea.description, 'Only you see it.')
    assert.strictEqual(textarea.control.rows, 6)

    await textarea.fillIn('Second')
    assert.strictEqual(scene.state['notes'], 'Second')
    assert.strictEqual(scene.state['touched'], true)
    await a11yAudit()
  })

  test('without a binding, it keeps its own value and shows the flags', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Textarea',
        props: { label: 'Bio', value: 'Hi', required: true, error: 'Too short.' },
      },
    })
    const textarea = new TextareaHarness('root')

    await textarea.fillIn('Hello')
    assert.strictEqual(textarea.value, 'Hello')
    assert.true(textarea.isRequired)
    assert.true(textarea.isInvalid)
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })
})
