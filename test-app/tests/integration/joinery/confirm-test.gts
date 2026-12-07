import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { settled } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { z } from 'zod'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { AlertDialogHarness, ButtonHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { renderSpec } from '../../helpers/joinery.gts'

const actions = defineCatalog({
  components: {},
  actions: {
    remove: {
      description: 'Removes an item.',
      params: z.strictObject({ id: z.number() }),
      confirm: { title: 'Delete the item?', description: 'You cannot undo this.' },
    },
  },
})
const withActions = mergeCatalogs(catalog, actions)

const elements = {
  root: {
    type: 'Button',
    props: { label: 'Delete' },
    on: { press: { action: 'remove', params: { id: 4 } } },
  },
}

module('Integration | joinery | Confirm', function (hooks) {
  setupRenderingTest(hooks)

  test('the action runs after the user confirms', async function (assert) {
    const removed: unknown[] = []
    const scene = await renderSpec(elements, {
      catalog: withActions,
      actions: { remove: params => void removed.push(params) },
    })
    const button = new ButtonHarness('root')

    await button.click()
    const dialog = new AlertDialogHarness('mq-confirm')
    const confirm = scene.harness.confirmDialog
    assert.true(dialog.isOpen)
    assert.strictEqual(confirm.title, 'Delete the item?')
    assert.strictEqual(confirm.description, 'You cannot undo this.')
    await scene.harness.textOf(confirm.cancelButton).should.equal('Cancel')
    await scene.harness.textOf(confirm.confirmButton).should.equal('Confirm')
    assert.deepEqual(removed, [], 'the handler waits')
    await a11yAudit()

    await scene.harness.confirm()
    await settled()
    assert.deepEqual(removed, [{ id: 4 }])
    assert.false(scene.harness.isConfirmOpen)
    await a11yAudit()
  })

  test('cancel and Escape refuse the action', async function (assert) {
    const removed: unknown[] = []
    const scene = await renderSpec(elements, {
      catalog: withActions,
      actions: { remove: params => void removed.push(params) },
    })
    const button = new ButtonHarness('root')

    await button.click()
    await scene.harness.cancel()
    assert.false(scene.harness.isConfirmOpen)

    await scene.harness.clickOn(button.element)
    const dialog = new AlertDialogHarness('mq-confirm')
    await dialog.pressEscape()
    assert.false(scene.harness.isConfirmOpen)
    assert.deepEqual(removed, [])
    assert.deepEqual(scene.events, [])
    await a11yAudit()
  })
})
