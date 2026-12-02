import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render, settled, waitUntil } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'
import TestingScriptedStream from 'docs-app/examples/testing-scripted-stream'

module('Example | testing-scripted-stream', function (hooks) {
  setupRenderingTest(hooks)

  test('each push sends one patch, and a child that did not arrive is a skeleton', async function (assert) {
    const stream = scriptedStream()
    await render(<template><TestingScriptedStream @source={{stream}} /></template>)
    const spec = new RenderHarness()

    // `click()` waits for the end of the stream, so the test presses the button itself.
    document.querySelector<HTMLButtonElement>('[data-test-play]')!.click()
    stream.push({ op: 'add', path: '/root', value: 'main' })
    stream.push({
      op: 'add',
      path: '/elements/main',
      value: { type: 'Card', props: { title: 'A status card' }, children: ['note'] },
    })
    await waitUntil(() => spec.has('main'))
    assert.deepEqual(spec.skeletons, ['note'], 'the stream is open, so the child is a skeleton')
    assert.dom('[data-test-status]').hasText('Streaming')

    stream.push({
      op: 'add',
      path: '/elements/note',
      value: { type: 'Text', props: { text: 'The last patch arrived.' } },
    })
    stream.end()
    await settled()
    assert.deepEqual(spec.skeletons, [])
    assert.dom(spec.find('note')).hasText('The last patch arrived.')
    assert.dom('[data-test-status]').hasText('Done')
    await a11yAudit()
  })

  test('the guide plays the recording', async function (assert) {
    await render(<template><TestingScriptedStream /></template>)
    document.querySelector<HTMLButtonElement>('[data-test-play]')!.click()
    await settled()
    assert.dom(new RenderHarness().find('note')).hasText('The last patch arrived.')
    await a11yAudit()
  })
})
