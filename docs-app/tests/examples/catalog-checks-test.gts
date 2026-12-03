import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import CatalogChecks from 'docs-app/examples/catalog-checks'

module('Example | catalog-checks', function (hooks) {
  setupRenderingTest(hooks)

  test('validate, repair, prompt, pick and mergeCatalogs', async function () {
    await render(<template><CatalogChecks /></template>)
    const example = new ExampleHarness()
    await example.output('issues').should.include('unknown-type')
    await example.output('issues').should.include('invalid-props')
    await example.output('repairs').should.include('removed-prop')
    await example.output('prompt').should.include('### Heading')
    await example.output('pick').should.equal('Heading, Stack')
    await example.output('merged').should.equal('Heading, Stack, Button, Badge')
    await a11yAudit()
  })
})
