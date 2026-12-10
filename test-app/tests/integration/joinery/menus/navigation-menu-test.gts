import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { NavigationMenuHarness, tab } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const items = [
  {
    label: 'Getting started',
    links: [
      { label: 'Introduction', href: '/docs', description: 'What it is.' },
      { label: 'Installation', href: '/docs/install', description: 'How to install it.' },
    ],
  },
  { label: 'Docs', href: '/docs' },
]

module('Integration | joinery | NavigationMenu', function (hooks) {
  setupRenderingTest(hooks)

  test('an item with links opens a panel; an item with an href is a link', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'NavigationMenu', props: { items, label: 'Main' } },
    })
    const nav = new NavigationMenuHarness('root')

    assert.strictEqual(nav.element, scene.harness.find('root'))
    await scene.harness.attributeOf(nav.element, 'aria-label').should.equal('Main')
    assert.deepEqual(nav.triggerLabels, ['Getting started'])
    assert.deepEqual(nav.listLinks, ['Docs'])
    await scene.harness.attributeOf(nav.listLink('Docs'), 'href').should.equal('/docs')
    await a11yAudit()

    const start = nav.item('Getting started')
    await start.open()
    assert.true(start.isOpen)
    assert.strictEqual(start.links.length, 2)
    await scene.harness
      .attributeOf(start.link('Installation'), 'href')
      .should.equal('/docs/install')
    await scene.harness.textOf(start.link('Installation')).should.match(/How to install it\./)
    await a11yAudit()
  })

  test('the keyboard opens an item and moves into its links', async function (assert) {
    await renderSpec({ root: { type: 'NavigationMenu', props: { items } } })
    const nav = new NavigationMenuHarness('root')
    const start = nav.item('Getting started')

    await start.openWithKeyboard()
    assert.true(start.isOpen)
    await tab()
    await new RenderHarness().isFocused(start.link('Introduction')).should.be.true()
    await nav.pressEscape()
    assert.false(start.isOpen)
    await new RenderHarness().isFocused(start.trigger).should.be.true()
    await a11yAudit()
  })

  test('the catalog refuses a script URL', function (assert) {
    const bad = { items: [{ label: 'x', href: 'javascript:alert(1)' }] }
    assert.false(catalog.validateProps('NavigationMenu', bad).ok)
    const nested = { items: [{ label: 'x', links: [{ label: 'y', href: 'javascript:alert(1)' }] }] }
    assert.false(catalog.validateProps('NavigationMenu', nested).ok)
  })

  test('an item has an href or links, not both and not neither', function (assert) {
    const links = [{ label: 'y', href: '/y' }]
    assert.false(catalog.validateProps('NavigationMenu', { items: [{ label: 'x' }] }).ok)
    assert.false(
      catalog.validateProps('NavigationMenu', { items: [{ label: 'x', href: '/x', links }] }).ok,
    )
    assert.true(catalog.validateProps('NavigationMenu', { items: [{ label: 'x', links }] }).ok)
  })
})
