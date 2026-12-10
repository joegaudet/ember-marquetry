import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { settled } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ButtonHarness, IconHarness } from '@ember-joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Button', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders a Joinery button and starts the press action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Button',
          props: { label: 'Add', variant: 'secondary', size: 'sm' },
          on: { press: { action: 'state.set', params: { path: '/count', value: 1 } } },
        },
      },
      { state: { count: 0 } },
    )
    const button = new ButtonHarness('root')

    assert.strictEqual(button.element, scene.harness.find('root'))
    assert.strictEqual(button.label, 'Add')
    assert.strictEqual(button.variant, 'secondary')
    assert.strictEqual(button.size, 'sm')
    await scene.harness.attributeOf(button.element, 'type').should.equal('button')

    await button.click()
    assert.deepEqual(scene.state, { count: 1 })
    assert.deepEqual(scene.actionNames, ['state.set'])
    await a11yAudit()
  })

  test('a disabled button starts no action', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Button',
        props: { label: 'Add', disabled: true },
        on: { press: { action: 'state.set', params: { path: '/count', value: 1 } } },
      },
    })
    const button = new ButtonHarness('root')

    assert.true(button.isDisabled)
    button.element.click()
    await settled()
    assert.deepEqual(scene.events, [])
    await a11yAudit()
  })

  test('it shows an icon, and an icon size keeps the label as the name', async function (assert) {
    await renderSpec({
      root: { type: 'Stack', children: ['a', 'b'] },
      a: { type: 'Button', props: { label: 'Next', icon: 'arrow-right', iconPosition: 'end' } },
      b: { type: 'Button', props: { label: 'Delete', icon: 'trash-2', size: 'icon' } },
    })
    const next = new ButtonHarness('a')
    const remove = new ButtonHarness('b')

    assert.strictEqual(next.text, 'Next')
    assert.true(new IconHarness({ within: next }).isDecorative)
    assert.strictEqual(next.element.lastElementChild?.tagName, 'svg', 'the icon is at the end')
    assert.strictEqual(remove.label, 'Delete')
    assert.strictEqual(remove.text, '')
    assert.strictEqual(remove.size, 'icon')
    await a11yAudit()
  })

  test('an icon name that is not in the map is removed', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Button', props: { label: 'Go', icon: 'skull', onclick: 'alert(1)' } },
    })
    const button = new ButtonHarness('root')

    assert.deepEqual(scene.harness.fallbacks, [])
    await new RenderHarness({ within: button.element }).countOf('svg').should.equal(0)
    await scene.harness.attributeOf(button.element, 'onclick').should.be.null()
    await a11yAudit()
  })
})
