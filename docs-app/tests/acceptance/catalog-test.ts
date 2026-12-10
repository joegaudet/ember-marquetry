import { module, test } from 'qunit'
import { GuideHarness, setupApplicationTest } from 'docs-app/tests/helpers'
import { visit, waitFor } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness, the } from '@ember-marquetry/test-support'
import { catalogExamples, guideCatalog } from 'docs-app/guide-catalog'

/** The Components section: a page for each catalog component, generated from the catalog. */
module('Acceptance | catalog components', function (hooks) {
  setupApplicationTest(hooks)

  test("a component's page: its description, props, events and a live example", async function (assert) {
    await visit('/components/button.md')
    await waitFor('[data-test-catalog-example] [data-test-catalog-spec] pre', { timeout: 15000 })
    const guide = new GuideHarness()
    await guide.textOf('.guide-prose h1').should.equal('Button')
    await guide
      .textOf('[data-test-catalog-description]')
      .should.equal(guideCatalog.components['Button']!.description)
    const rows = await guide.rows('[data-test-catalog-props] tbody tr')
    // The first prop, from the schema.
    await the(rows[0]?.slice(0, 3)).should.eql(['label', 'string', 'Yes'])
    await guide.textOf('[data-test-catalog-events]').should.equal('press')
    await guide.countOf('[data-test-catalog-slots]').should.equal(0)

    const spec = new RenderHarness()
    assert.true(spec.has('save'))
    assert.deepEqual(spec.fallbacks, [], 'the example is valid')
    await guide.clickOn('[data-test-mq-element="save"]')
    // The state action ran with no error.
    await guide.countOf('.guide-error').should.equal(0)
    // The spec shows as JSON.
    await guide.textOf('[data-test-catalog-spec]').should.include('"state.set"')
    await a11yAudit()
  })

  test('a component with slots and children', async function () {
    await visit('/components/card.md')
    await waitFor('[data-test-catalog-example]', { timeout: 15000 })
    const guide = new GuideHarness()
    await guide.texts('[data-test-catalog-slots] li').should.eql(['action', 'footer'])
    await guide
      .textOf('[data-test-catalog-children]')
      .should.equal('The component renders its children.')
    await a11yAudit()
  })

  test('the overview lists each component in its group', async function () {
    await visit('/components/index.md')
    await waitFor('[data-test-catalog-group]', { timeout: 15000 })
    const guide = new GuideHarness()
    const links = await guide.texts('[data-test-catalog-group] a')
    await the(links.sort()).should.eql(Object.keys(catalogExamples).sort())
    await guide.textOf('[data-test-catalog-group="Layout"]').should.include('GridAreas')
    await guide.clickOn('[data-test-catalog-group="Layout"] a[href="/components/grid-areas.md"]')
    await waitFor('[data-test-catalog-example]', { timeout: 15000 })
    await guide.textOf('.guide-prose h1').should.equal('GridAreas')
    await a11yAudit()
  })
})
