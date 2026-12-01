import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { TraceHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Trace', function (hooks) {
  setupRenderingTest(hooks)

  test('each line has a title, a description, a status and an icon', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Trace',
        props: {
          lines: [
            { title: 'Read 3 files', description: '1.2s', icon: 'file-text' },
            { title: 'Search the web', status: 'running', icon: 'search' },
            { title: 'Call the API', status: 'error' },
            { title: 'Write the report', status: 'pending' },
          ],
        },
      },
    })
    const trace = new TraceHarness('root')

    assert.strictEqual(trace.element, scene.harness.find('root'))
    assert.deepEqual(trace.titles, [
      'Read 3 files',
      'Search the web',
      'Call the API',
      'Write the report',
    ])
    const [read, search, call, write] = trace.lines
    assert.strictEqual(read?.description, '1.2s')
    assert.strictEqual(read?.icons.length, 1)
    assert.strictEqual(read?.status, null, 'done work has no status')
    assert.true(search?.isRunning)
    assert.true(call?.isError)
    assert.true(write?.isPending)
    assert.false(call?.hasDescription)
    await a11yAudit()
  })
})
