import { module, test } from 'qunit'
import { setupApplicationTest } from 'docs-app/tests/helpers'
import { click, findAll, visit, waitFor } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import { catalogExamples, guideCatalog } from 'docs-app/guide-catalog'

/** The Components section: a page for each catalog component, generated from the catalog. */
module('Acceptance | catalog components', function (hooks) {
  setupApplicationTest(hooks)

  test("a component's page: its description, props, events and a live example", async function (assert) {
    await visit('/components/button.md')
    await waitFor('[data-test-catalog-example] [data-test-catalog-spec] pre', { timeout: 15000 })
    assert.dom('.guide-prose h1').hasText('Button')
    assert
      .dom('[data-test-catalog-description]')
      .hasText(guideCatalog.components['Button']!.description)
    const rows = findAll('[data-test-catalog-props] tbody tr').map(row =>
      [...row.querySelectorAll('td')].slice(0, 3).map(cell => cell.textContent?.trim()),
    )
    assert.deepEqual(rows[0], ['label', 'string', 'Yes'], 'the first prop, from the schema')
    assert.dom('[data-test-catalog-events]').hasText('press')
    assert.dom('[data-test-catalog-slots]').doesNotExist()

    const spec = new RenderHarness()
    assert.true(spec.has('save'))
    assert.deepEqual(spec.fallbacks, [], 'the example is valid')
    await click('[data-test-mq-element="save"]')
    assert.dom('.guide-error').doesNotExist('the state action ran with no error')
    assert.dom('[data-test-catalog-spec]').includesText('"state.set"', 'the spec shows as JSON')
    await a11yAudit()
  })

  test('a component with slots and children', async function (assert) {
    await visit('/components/card.md')
    await waitFor('[data-test-catalog-example]', { timeout: 15000 })
    assert.deepEqual(
      findAll('[data-test-catalog-slots] li').map(slot => slot.textContent?.trim()),
      ['action', 'footer'],
    )
    assert.dom('[data-test-catalog-children]').hasText('The component renders its children.')
    await a11yAudit()
  })

  test('the overview lists each component in its group', async function (assert) {
    await visit('/components/index.md')
    await waitFor('[data-test-catalog-group]', { timeout: 15000 })
    const links = findAll('[data-test-catalog-group] a').map(link => link.textContent?.trim())
    assert.deepEqual(links.sort(), Object.keys(catalogExamples).sort())
    assert.dom('[data-test-catalog-group="Layout"]').includesText('GridAreas')
    await click('[data-test-catalog-group="Layout"] a[href="/components/grid-areas.md"]')
    await waitFor('[data-test-catalog-example]', { timeout: 15000 })
    assert.dom('.guide-prose h1').hasText('GridAreas')
    await a11yAudit()
  })
})
