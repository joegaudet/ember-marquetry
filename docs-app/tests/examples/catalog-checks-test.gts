import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import CatalogChecks from 'docs-app/examples/catalog-checks'

module('Example | catalog-checks', function (hooks) {
  setupRenderingTest(hooks)

  test('validate, repair, prompt, pick and mergeCatalogs', async function (assert) {
    await render(<template><CatalogChecks /></template>)
    assert.dom('[data-test-issues]').includesText('unknown-type')
    assert.dom('[data-test-issues]').includesText('invalid-props')
    assert.dom('[data-test-repairs]').includesText('removed-prop')
    assert.dom('[data-test-prompt]').includesText('### Heading')
    assert.dom('[data-test-pick]').hasText('Heading, Stack')
    assert.dom('[data-test-merged]').hasText('Heading, Stack, Button, Badge')
    await a11yAudit()
  })
})
