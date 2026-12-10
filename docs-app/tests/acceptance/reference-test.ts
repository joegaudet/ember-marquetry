import { module, test } from 'qunit'
import { GuideHarness, setupApplicationTest } from 'docs-app/tests/helpers'
import { visit, waitFor } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import API_PACKAGES from 'docs-app/api-packages.json'

const moduleOf = (id: string) => `[data-test-api-module="${id}"]`
const exportOf = (name: string) => `[data-test-api-export="${name}"]`

/**
 * The import line of a module: its text, and the colours of the guide's Shiki on it. Shiki
 * puts each token in a `<span>` with its colour.
 */
async function assertImportLine(id: string, from: string) {
  const guide = new GuideHarness()
  const line = `${moduleOf(id)} pre.api-import`
  await guide
    .textOf(line)
    .should.match(new RegExp(`^import (type )?\\{ [\\w, ]+ \\} from '${from}'$`))
  // The import line has colour.
  await guide.countOf(`${line} code > span.line > span[style*="color"]`).should.be.above(0)
}

/** Opens a module of the page's reference, and waits for its docs to render. */
async function open(id: string, expected: string) {
  await new GuideHarness().clickOn(`${moduleOf(id)} > summary`)
  await waitFor(`${moduleOf(id)} ${expected}`, { timeout: 20000 })
}

/**
 * The Reference pages are generated from each package's type declarations (Kolay's TypeDoc
 * JSON, refined by api-docs.mjs): every public module, and opened, each export's docs.
 */
module('Acceptance | API reference', function (hooks) {
  setupApplicationTest(hooks)

  test('each package has its page, and the page lists its modules', async function () {
    for (const name of API_PACKAGES) {
      const page = name.replace('@ember-marquetry/', '')
      await visit(`/reference/${page}.md`)
      await waitFor(`[data-test-api-reference="${name}"] [data-test-api-module]`, {
        timeout: 20000,
      })
      await new GuideHarness().textOf('[data-test-api-count]').should.include('modules')
    }
  })

  test("a plain TypeScript package: a function's docs", async function () {
    await visit('/reference/core.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    const guide = new GuideHarness()
    // The modules start closed.
    await guide.attributeOf(moduleOf('index'), 'open').should.be.null()
    await guide.textOf(`${moduleOf('index')} summary`).should.include('@ember-marquetry/core')
    await open('index', `${exportOf('defineCatalog')} .typedoc__declaration`)
    await guide.textOf(`${exportOf('defineCatalog')} [data-test-api-kind]`).should.equal('function')
    await assertImportLine('index', '@ember-marquetry/core')
    await a11yAudit()
  })

  test("a component's arguments", async function (assert) {
    await visit('/reference/ember.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    await open('index', `${exportOf('Render')} .typedoc__component-signature__arg`)
    const render = new GuideHarness({ within: new GuideHarness().elementAt(exportOf('Render')) })
    await render.textOf('[data-test-api-kind]').should.equal('component')
    const args = await render.texts('.typedoc__component-signature__arg .typedoc__name')
    for (const arg of ['@spec', '@catalog', '@registry', '@streaming', '@actions']) {
      assert.true(args.includes(arg), arg)
    }
    await a11yAudit()
  })

  test("an add-on's subpaths, each with its import", async function () {
    await visit('/reference/joinery.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    await new GuideHarness()
      .attributes('[data-test-api-module]', 'data-test-api-module')
      .should.eql(['index', 'a2ui', 'chart', 'code-block', 'data-table', 'test-support'])
    await open('test-support', `${exportOf('GridAreasHarness')} .typedoc__declaration`)
    await assertImportLine('test-support', '@ember-marquetry/joinery/test-support')
    await a11yAudit()
  })

  test('the harnesses of the test support', async function () {
    await visit('/reference/test-support.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    const guide = new GuideHarness()
    // One entry point.
    await guide.attributes('[data-test-api-module]', 'data-test-api-module').should.eql(['index'])
    await open('index', `${exportOf('RenderHarness')} .typedoc__declaration`)
    await guide.textOf(exportOf('RenderHarness')).should.include('fallbacks')
    await a11yAudit()
  })
})
