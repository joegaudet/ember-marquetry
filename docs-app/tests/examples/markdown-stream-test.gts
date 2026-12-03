import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { MarkdownHarness } from '@ember-marquetry/chat/test-support'
import MarkdownStream from 'docs-app/examples/markdown-stream'

module('Example | markdown-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('streamed markdown renders with components, and HTML stays text', async function () {
    await render(<template><MarkdownStream /></template>)
    await new ExampleHarness().play()
    const markdown = new MarkdownHarness()
    await markdown.headings().should.include('Release notes')
    await markdown.bold().should.include('faster')
    // A GFM table is a Joinery Table.
    await markdown.tables().should.equal(1)
    // HTML stays text, and a script URL shows as its text.
    await markdown.scripts().should.equal(0)
    await markdown.text().should.include('<script>alert(1)</script>')
    await markdown.links().should.eql([])
    await a11yAudit()
  })
})
