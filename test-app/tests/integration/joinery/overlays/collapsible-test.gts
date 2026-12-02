import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, CollapsibleHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const collapsible = {
  root: {
    type: 'Collapsible',
    props: {},
    children: ['body'],
    slots: { trigger: ['toggle'] },
  },
  toggle: { type: 'Button', props: { label: 'Details', variant: 'ghost' } },
  body: { type: 'Text', props: { text: '100 Market St' } },
}

module('Integration | joinery | Collapsible', function (hooks) {
  setupRenderingTest(hooks)

  test('the Button in the trigger slot opens and closes the content', async function (assert) {
    const scene = await renderSpec(collapsible)
    const harness = new CollapsibleHarness('root')

    assert.strictEqual(harness.element, scene.harness.find('root'))
    assert.strictEqual(harness.trigger, new ButtonHarness('toggle').element)
    assert.false(harness.isOpen)
    assert.strictEqual(harness.text, '')
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.true(harness.controlsContent)
    assert.strictEqual(harness.text, '100 Market St')
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
    await a11yAudit()
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...collapsible,
        root: {
          ...collapsible.root,
          props: { open: { $bind: '/expanded' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { expanded: true } },
    )
    const harness = new CollapsibleHarness('root')

    assert.true(harness.isOpen, 'the state opens it')
    await harness.close()
    assert.deepEqual(scene.state, { expanded: false, seen: true })
    await a11yAudit()
  })

  test('a disabled collapsible does not open', async function (assert) {
    await renderSpec({ ...collapsible, root: { ...collapsible.root, props: { disabled: true } } })
    const harness = new CollapsibleHarness('root')

    assert.true(harness.isDisabled)
    assert.false(harness.isOpen)
    await a11yAudit()
  })
})
