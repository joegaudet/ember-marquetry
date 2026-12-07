import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, DialogHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const dialog = {
  root: {
    type: 'Dialog',
    props: { title: 'Edit profile', description: 'Change your name.' },
    children: ['name'],
    slots: { trigger: ['open'], footer: ['save'] },
  },
  open: { type: 'Button', props: { label: 'Edit' } },
  name: { type: 'Input', props: { label: 'Name', value: { $bind: '/name' } } },
  save: { type: 'Button', props: { label: 'Save' } },
}

module('Integration | joinery | Dialog', function (hooks) {
  setupRenderingTest(hooks)

  test('the Button in the trigger slot opens the dialog', async function (assert) {
    const scene = await renderSpec(dialog, { state: { name: 'Ada' } })
    const harness = new DialogHarness('root')
    const trigger = new ButtonHarness('open')

    assert.false(harness.isOpen)
    assert.strictEqual(harness.trigger, trigger.element, 'the catalog Button is the trigger')
    await scene.harness.attributeOf(trigger.element, 'aria-haspopup').should.equal('dialog')
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.label, 'Edit profile')
    assert.strictEqual(harness.descriptionText, 'Change your name.')
    assert.true(harness.content?.contains(scene.harness.find('name')))
    assert.true(harness.content?.contains(scene.harness.find('save')))
    await a11yAudit()

    await harness.close()
    assert.false(harness.isOpen)
    // The focus goes back to the trigger.
    await scene.harness.isFocused(trigger.element).should.be.true()
    assert.deepEqual(scene.state, { name: 'Ada' }, 'with no binding, the state does not change')
  })

  test('a Button in the content is not a trigger', async function (assert) {
    const scene = await renderSpec(dialog)
    const harness = new DialogHarness('root')

    await harness.open()
    await scene.harness
      .attributeOf(new ButtonHarness('save').element, 'aria-haspopup')
      .should.be.null()
    await new ButtonHarness('save').click()
    assert.true(harness.isOpen)
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...dialog,
        root: {
          ...dialog.root,
          props: { title: 'Edit profile', open: { $bind: '/editing' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
        save: {
          type: 'Button',
          props: { label: 'Save' },
          on: { press: { action: 'state.set', params: { path: '/editing', value: false } } },
        },
      },
      { state: { editing: true } },
    )
    const harness = new DialogHarness('root')

    assert.true(harness.isOpen, 'the state opens the dialog')
    await new ButtonHarness('save').click()
    assert.false(harness.isOpen, 'a state action closes the dialog')

    await harness.open()
    assert.strictEqual(scene.state['editing'], true)
    assert.strictEqual(scene.state['seen'], true)
    await harness.pressEscape()
    assert.strictEqual(scene.state['editing'], false)
    await a11yAudit()
  })
})
