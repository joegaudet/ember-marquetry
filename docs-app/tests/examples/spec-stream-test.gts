import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { GridAreasHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import SpecStream from 'docs-app/examples/spec-stream'

module('Example | spec-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('each patch line builds the flat spec, and the render follows it', async function () {
    await render(<template><SpecStream /></template>)
    const example = new ExampleHarness()
    await example.output('patch-count').should.equal('0 patches')

    await example.play()
    await example.output('patch-count').should.equal('11 patches')
    await example.output('spec-json').should.include('"root": "layout"')
    await example.output('spec-json').should.include('"type": "GridAreas"')
    await new GridAreasHarness('layout').read('shownAreas').should.eql(['header', 'main', 'side'])
    await new RenderHarness().read('fallbacks').should.eql([])
    await a11yAudit()
  })
})
