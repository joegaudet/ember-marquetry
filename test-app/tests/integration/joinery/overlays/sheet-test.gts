import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, SheetHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const sheet = {
  root: {
    type: 'Sheet',
    props: { title: 'Filters', description: 'Narrow the list.', side: 'left' },
    children: ['name'],
    slots: { trigger: ['open'], footer: ['apply'] },
  },
  open: { type: 'Button', props: { label: 'Filters' } },
  name: { type: 'Input', props: { label: 'Name' } },
  apply: { type: 'Button', props: { label: 'Apply' } },
}

module('Integration | joinery | Sheet', function (hooks) {
  setupRenderingTest(hooks)

  test('the Button in the trigger slot opens the sheet at its side', async function (assert) {
    const scene = await renderSpec(sheet)
    const harness = new SheetHarness('root')

    assert.false(harness.isOpen)
    assert.strictEqual(harness.trigger, new ButtonHarness('open').element)
    await a11yAudit()

    await harness.open()
    assert.true(harness.isOpen)
    assert.strictEqual(harness.side, 'left')
    assert.strictEqual(harness.label, 'Filters')
    assert.strictEqual(harness.descriptionText, 'Narrow the list.')
    assert.true(harness.content?.contains(scene.harness.find('name')))
    assert.true(harness.content?.contains(scene.harness.find('apply')))
    await a11yAudit()

    await harness.pressEscape()
    assert.false(harness.isOpen)
    assert.deepEqual(scene.state, {}, 'with no binding, the state does not change')
  })

  test('it binds open to the state and starts the openChange action', async function (assert) {
    const scene = await renderSpec(
      {
        ...sheet,
        root: {
          ...sheet.root,
          props: { title: 'Filters', open: { $bind: '/filters' } },
          on: { openChange: { action: 'state.set', params: { path: '/seen', value: true } } },
        },
      },
      { state: { filters: true } },
    )
    const harness = new SheetHarness('root')

    assert.true(harness.isOpen, 'the state opens the sheet')
    assert.strictEqual(harness.side, 'right', 'the default side')
    await harness.close()
    assert.deepEqual(scene.state, { filters: false, seen: true })
    await a11yAudit()
  })
})
