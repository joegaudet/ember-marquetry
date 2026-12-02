import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { render, rerender, settled, waitUntil } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { Generation, Render } from '@ember-marquetry/ember'
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'
import { catalog } from '../fixtures/catalog'
import { registry } from '../fixtures/registry.gts'

module('Integration | Render with a Generation', function (hooks) {
  setupRenderingTest(hooks)

  test('the interface builds while the stream is open', async function (assert) {
    const generation = new Generation({ owner: this.owner, catalog })
    const stream = scriptedStream()
    await render(
      <template>
        <Render
          @spec={{generation.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @streaming={{generation.isStreaming}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    // `settled()` waits for the end of the stream, so the test uses `rerender()` until then.
    generation.run(stream)
    stream.push({ op: 'add', path: '/root', value: 'main' })
    stream.push({
      op: 'add',
      path: '/elements/main',
      value: { type: 'Stack', children: ['title', 'body'] },
    })
    stream.push({
      op: 'add',
      path: '/elements/title',
      value: { type: 'Text', props: { text: { $state: '/title' } } },
    })
    stream.push({ op: 'add', path: '/state/title', value: 'Orders' })
    await waitUntil(() => generation.spec.state['title'] === 'Orders')
    await rerender()

    assert.dom(harness.find('title')).hasText('Orders')
    assert.deepEqual(harness.skeletons, ['body'])
    await a11yAudit()

    stream.push({
      op: 'add',
      path: '/elements/body',
      value: { type: 'Text', props: { text: 'Ready' } },
    })
    stream.end()
    await settled()

    assert.dom(harness.find('body')).hasText('Ready')
    assert.deepEqual(harness.skeletons, [])
    assert.deepEqual(harness.fallbacks, [])
    await a11yAudit()
  })
})
