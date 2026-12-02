import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import MarkdownStream from 'docs-app/examples/markdown-stream'

module('Example | markdown-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('streamed markdown renders with components, and HTML stays text', async function (assert) {
    await render(<template><MarkdownStream /></template>)
    await click('[data-test-play]')
    assert.dom('[data-test-mq-markdown] h2').hasText('Release notes')
    assert.dom('[data-test-mq-markdown] strong').hasText('faster')
    assert.dom('[data-test-mq-markdown] table').exists('a GFM table is a Joinery Table')
    assert.dom('[data-test-mq-markdown] script').doesNotExist()
    assert.dom('[data-test-mq-markdown]').includesText('<script>alert(1)</script>')
    assert.dom('[data-test-mq-markdown] a[href^="javascript"]').doesNotExist()
    await a11yAudit()
  })
})
