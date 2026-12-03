import { module, test } from 'qunit'
import { ExampleHarness, setupRenderingTest } from 'docs-app/tests/helpers'
import { render, settled, waitUntil } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'
import TestingScriptedStream from 'docs-app/examples/testing-scripted-stream'

module('Example | testing-scripted-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('each push sends one patch, and a child that did not arrive is a skeleton', async function () {
    const stream = scriptedStream()
    await render(<template><TestingScriptedStream @source={{stream}} /></template>)
    const example = new ExampleHarness()
    const spec = new RenderHarness()

    // `play()` waits for the end of the stream, so the test uses `start()`.
    example.start()
    stream.push({ op: 'add', path: '/root', value: 'main' })
    stream.push({
      op: 'add',
      path: '/elements/main',
      value: { type: 'Card', props: { title: 'A status card' }, children: ['note'] },
    })
    await waitUntil(() => spec.has('main'))
    // The stream is open, so the child is a skeleton.
    await spec.read('skeletons').should.eql(['note'])
    await example.output('status').should.equal('Streaming')

    stream.push({
      op: 'add',
      path: '/elements/note',
      value: { type: 'Text', props: { text: 'The last patch arrived.' } },
    })
    stream.end()
    await settled()
    await spec.read('skeletons').should.eql([])
    await spec.text('note').should.equal('The last patch arrived.')
    await example.output('status').should.equal('Done')
    await a11yAudit()
  })

  test('the guide plays the recording', async function () {
    await render(<template><TestingScriptedStream /></template>)
    new ExampleHarness().start()
    await settled()
    await new RenderHarness().text('note').should.equal('The last patch arrived.')
    await a11yAudit()
  })
})
