import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonGroupHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | ButtonGroup', function (hooks) {
  setupRenderingTest(hooks)

  test('it groups its Button children under a name', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'ButtonGroup',
        props: { label: 'Text style', orientation: 'vertical' },
        children: ['bold', 'italic'],
      },
      bold: { type: 'Button', props: { label: 'Bold', variant: 'outline' } },
      italic: { type: 'Button', props: { label: 'Italic', variant: 'outline' } },
    })
    const group = new ButtonGroupHarness('root')

    assert.strictEqual(group.element, scene.harness.find('root'))
    assert.strictEqual(group.role, 'group')
    assert.strictEqual(group.label, 'Text style')
    assert.strictEqual(group.orientation, 'vertical')
    assert.strictEqual(group.buttons.length, 2)
    await a11yAudit()
  })
})
