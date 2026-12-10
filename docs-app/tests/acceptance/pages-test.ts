import { module, test } from 'qunit'
import { GuideHarness, setupApplicationTest } from 'docs-app/tests/helpers'
import { visit, waitFor, waitUntil } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'

/**
 * Every guide page, as `<section>/<page>.md`, straight from docs-app/app/templates: a new page
 * is tested as soon as it exists, with no list to edit. The Components pages are generated
 * (catalog-pages.mjs), so the build writes them before this glob runs.
 */
const PAGES = Object.keys(
  import.meta.glob('../../app/templates/**/*.md', { query: '?raw', import: 'default' }),
)
  .map(path => path.replace('../../app/templates/', ''))
  .sort()

/** The sections, in the order of app/templates/meta.json. */
const SECTIONS = [
  'getting-started',
  'concepts',
  'interfaces',
  'adapters',
  'tools',
  'production',
  'components',
  'reference',
]

module('Acceptance | guide pages', function (hooks) {
  setupApplicationTest(hooks)

  test('every section of the plan has pages', function (assert) {
    const sections = new Set(PAGES.map(page => page.split('/')[0]))
    for (const section of SECTIONS) assert.true(sections.has(section), section)
  })

  for (const page of PAGES) {
    test(`${page} renders`, async function (assert) {
      await visit(`/${page}`)
      await waitFor('.guide-prose h1, .guide-error', { timeout: 15000 })
      const guide = new GuideHarness()
      // A page error shows its text in the failure.
      await guide.texts('.guide-error').should.eql([])
      await guide.countOf('.guide-prose h1').should.be.above(0)
      // Every section heading links to itself, so it can be shared.
      for (const heading of guide.elementsOf('.guide-prose h2[id]:not(.example h2)')) {
        await new GuideHarness({ within: heading })
          .attributeOf('a.heading-anchor', 'href')
          .should.equal(`#${heading.id}`)
      }
      // Every <Example> on the page found its file and rendered it.
      for (const element of guide.elementsOf('[data-test-example]')) {
        const example = new GuideHarness({ within: element })
        await waitUntil(() => !example.shows('.example-loading'), { timeout: 15000 })
        await waitUntil(() => example.shows('.example-preview'), { timeout: 15000 })
        await example.countOf('.example-preview').should.be.above(0)
      }
      // A catalog component's page: its example spec renders whole, with no fallback.
      if (guide.shows('[data-test-catalog-example]')) {
        const spec = new RenderHarness({ within: guide.elementAt('[data-test-catalog-example]') })
        assert.true(spec.has('root'), 'the root of the example renders')
        assert.deepEqual(spec.fallbacks, [], 'no fallback')
        assert.deepEqual(spec.skeletons, [], 'no skeleton')
      }
      await a11yAudit()
    })
  }

  test('the sidebar lists the sections and pages in order', async function (assert) {
    await visit('/getting-started/introduction.md')
    await waitFor('.guide-prose h1', { timeout: 15000 })
    // A section's own label: its text, without the list of its pages.
    const guide = new GuideHarness()
    const sections = guide.elementsOf('.guide-sidebar nav > ul > li').map(li =>
      [...li.childNodes]
        .filter(node => !(node instanceof HTMLUListElement))
        .map(node => node.textContent)
        .join('')
        .trim(),
    )
    assert.deepEqual(
      sections,
      [
        'Getting Started',
        'Concepts',
        'Interfaces',
        'Adapters',
        'Tools',
        'Production',
        'Components',
        'Reference',
      ],
      'the sections, in the order of the plan',
    )
    await guide.textOf('.guide-sidebar a.active').should.equal('Introduction')
  })

  test('the guide starts at the introduction', async function () {
    await visit('/')
    await waitFor('.guide-prose h1', { timeout: 15000 })
    await new GuideHarness().textOf('.guide-prose h1').should.equal('Introduction')
  })
})
