import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { AlertDialogHarness, ButtonHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const alert = {
  root: {
    type: 'AlertDialog',
    props: {
      title: 'Delete the project?',
      description: 'You cannot undo this.',
      confirmLabel: 'Delete',
      variant: 'destructive',
    },
    slots: { trigger: ['open'] },
    on: {
      confirm: { action: 'state.set', params: { path: '/deleted', value: true } },
      cancel: { action: 'state.set', params: { path: '/kept', value: true } },
    },
  },
  open: { type: 'Button', props: { label: 'Delete', variant: 'destructive' } },
}

module('Integration | joinery | AlertDialog', function (hooks) {
  setupRenderingTest(hooks)

  test('the trigger opens it; the action starts the confirm action', async function (assert) {
    const scene = await renderSpec(alert)
    const harness = new AlertDialogHarness('root')

    assert.false(harness.isOpen)
    assert.strictEqual(harness.trigger, new ButtonHarness('open').element)
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.label, 'Delete the project?')
    assert.strictEqual(harness.descriptionText, 'You cannot undo this.')
    await scene.harness.textOf(harness.actionButton).should.equal('Delete')
    // The default cancel label.
    await scene.harness.textOf(harness.cancelButton).should.equal('Cancel')
    await scene.harness.isFocused(harness.cancelButton).should.be.true()
    await a11yAudit()

    await harness.confirm()
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, { deleted: true }, 'with no binding, only the action writes')
  })

  test('the cancel button and Escape start the cancel action', async function (assert) {
    const scene = await renderSpec({
      ...alert,
      root: { ...alert.root, props: { ...alert.root.props, cancelLabel: 'Keep it' } },
    })
    const harness = new AlertDialogHarness('root')

    await harness.open()
    await scene.harness.textOf(harness.cancelButton).should.equal('Keep it')
    await harness.cancel()
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, { kept: true })

    const again = await renderSpec(alert)
    const second = new AlertDialogHarness('root')
    await second.open()
    await second.pressEscape()
    assert.false(second.isOpen)
    assert.deepEqual(again.state, { kept: true }, 'Escape cancels')
    await a11yAudit()
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'AlertDialog',
          props: { title: 'Leave?', confirmLabel: 'Leave', open: { $bind: '/asking' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { asking: true } },
    )
    const harness = new AlertDialogHarness('root')

    assert.true(harness.isOpen, 'the state opens it, with no trigger')
    await a11yAudit()
    await harness.confirm()
    assert.deepEqual(scene.state, { asking: false, seen: true })
  })
})
