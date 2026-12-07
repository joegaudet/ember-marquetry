import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { FieldHarness, InputHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Input', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: { type: 'Stack', children: ['name', 'echo'] },
        name: {
          type: 'Input',
          props: { label: 'Name', value: { $bind: '/name' }, placeholder: 'Your name' },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
        echo: { type: 'Text', props: { text: { $template: 'Hello ${/name}' } } },
      },
      { state: { name: 'Ada' } },
    )
    const input = new InputHarness('name')
    const field = new FieldHarness('name')

    assert.strictEqual(field.element, scene.harness.find('name'))
    assert.strictEqual(input.label, 'Name')
    assert.strictEqual(input.value, 'Ada')
    assert.strictEqual(input.placeholder, 'Your name')

    await input.fillIn('Grace')
    assert.strictEqual(scene.state['name'], 'Grace')
    assert.strictEqual(scene.state['touched'], true)
    await scene.harness.text('echo').should.equal('Hello Grace')
    assert.strictEqual(input.value, 'Grace')
    await a11yAudit()
  })

  test('without a binding, it keeps its own value', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Input', props: { label: 'Name', value: 'Ada' } },
    })
    const input = new InputHarness('root')

    assert.strictEqual(input.value, 'Ada')
    await input.fillIn('Grace')
    assert.strictEqual(input.value, 'Grace')
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('it shows the description, the error and the flags', async function (assert) {
    await renderSpec({
      root: {
        type: 'Input',
        props: {
          label: 'Email',
          type: 'email',
          description: 'For the receipt.',
          error: 'Enter an email address.',
          required: true,
          readOnly: true,
        },
      },
    })
    const input = new InputHarness('root')
    const field = new FieldHarness('root')

    assert.strictEqual(input.type, 'email')
    assert.strictEqual(field.description, 'For the receipt.')
    assert.strictEqual(field.error, 'Enter an email address.')
    assert.true(input.isInvalid)
    assert.true(input.isRequired)
    assert.true(input.isReadOnly)
    assert.strictEqual(input.description, 'For the receipt. Enter an email address.')
    await a11yAudit()
  })

  test('a hidden label stays the accessible name', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Input', props: { label: 'Search', hideLabel: true, type: 'search' } },
    })
    const input = new InputHarness('root')

    assert.strictEqual(input.label, 'Search')
    await scene.harness.attributeOf('label', 'class').should.include('mq-visually-hidden')
    await a11yAudit()
  })

  test('an input with no label shows the fallback', async function (assert) {
    const scene = await renderSpec({ root: { type: 'Input', props: { value: 'x' } } })

    assert.deepEqual(scene.harness.fallbacks, ['root'])
  })
})
