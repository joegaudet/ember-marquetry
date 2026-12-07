import { module, test } from 'qunit'
import { setupApplicationTest } from 'docs-app/tests/helpers'
import { click, find, findAll, visit, waitFor } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import API_PACKAGES from 'docs-app/api-packages.json'

const moduleOf = (id: string) => `[data-test-api-module="${id}"]`
const exportOf = (name: string) => `[data-test-api-export="${name}"]`

/**
 * The import line of a module: its text, and the colours of the guide's Shiki on it. Shiki
 * puts each token in a `<span>` with its colour.
 */
function assertImportLine(assert: Assert, id: string, from: string) {
  const line = `${moduleOf(id)} pre.api-import`
  // The text of the code, not the label of its copy button.
  assert
    .dom(`${line} > code`)
    .hasText(new RegExp(`^import (type )?\\{ [\\w, ]+ \\} from '${from}'$`))
  assert.dom(`${line} code > span.line > span[style*="color"]`).exists('the import line has colour')
}

/** Opens a module of the page's reference, and waits for its docs to render. */
async function open(id: string, expected: string) {
  await click(`${moduleOf(id)} > summary`)
  await waitFor(`${moduleOf(id)} ${expected}`, { timeout: 20000 })
}

/**
 * The Reference pages are generated from each package's type declarations (Kolay's TypeDoc
 * JSON, refined by api-docs.mjs): every public module, and opened, each export's docs.
 */
module('Acceptance | API reference', function (hooks) {
  setupApplicationTest(hooks)

  test('each package has its page, and the page lists its modules', async function (assert) {
    for (const name of API_PACKAGES) {
      const page = name.replace('@ember-marquetry/', '')
      await visit(`/reference/${page}.md`)
      await waitFor(`[data-test-api-reference="${name}"] [data-test-api-module]`, {
        timeout: 20000,
      })
      assert.dom('[data-test-api-count]').includesText('modules', name)
    }
  })

  test("a plain TypeScript package: a function's docs", async function (assert) {
    await visit('/reference/core.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    assert.dom(moduleOf('index')).doesNotHaveAttribute('open', 'modules start closed')
    assert.dom(`${moduleOf('index')} summary`).includesText('@ember-marquetry/core')
    await open('index', `${exportOf('defineCatalog')} .typedoc__declaration`)
    assert.dom(`${exportOf('defineCatalog')} [data-test-api-kind]`).hasText('function')
    assertImportLine(assert, 'index', '@ember-marquetry/core')
    await a11yAudit()
  })

  test("a component's arguments", async function (assert) {
    await visit('/reference/ember.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    await open('index', `${exportOf('Render')} .typedoc__component-signature__arg`)
    const render = find(exportOf('Render'))!
    assert.dom('[data-test-api-kind]', render).hasText('component')
    const args = [
      ...render.querySelectorAll('.typedoc__component-signature__arg .typedoc__name'),
    ].map(arg => arg.textContent?.trim())
    for (const arg of ['@spec', '@catalog', '@registry', '@streaming', '@actions']) {
      assert.true(args.includes(arg), arg)
    }
    await a11yAudit()
  })

  test("an add-on's subpaths, each with its import", async function (assert) {
    await visit('/reference/joinery.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    assert.deepEqual(
      findAll('[data-test-api-module]').map(module => module.getAttribute('data-test-api-module')),
      ['index', 'a2ui', 'chart', 'code-block', 'data-table', 'test-support'],
    )
    await open('test-support', `${exportOf('GridAreasHarness')} .typedoc__declaration`)
    assertImportLine(assert, 'test-support', '@ember-marquetry/joinery/test-support')
    await a11yAudit()
  })

  test('the harnesses of the test support', async function (assert) {
    await visit('/reference/test-support.md')
    await waitFor('[data-test-api-module]', { timeout: 20000 })
    const ids = findAll('[data-test-api-module]').map(module =>
      module.getAttribute('data-test-api-module'),
    )
    assert.deepEqual(ids, ['index'], 'one entry point')
    await open('index', `${exportOf('RenderHarness')} .typedoc__declaration`)
    assert.dom(exportOf('RenderHarness')).includesText('fallbacks')
    await a11yAudit()
  })
})
