import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { RatingHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Rating', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Rating',
          props: { label: 'Your rating', value: { $bind: '/stars' }, max: 5 },
          on: { change: { action: 'state.set', params: { path: '/rated', value: true } } },
        },
      },
      { state: { stars: 2 } },
    )
    const rating = new RatingHarness('root')

    assert.strictEqual(rating.element, scene.harness.find('root'))
    assert.strictEqual(rating.label, 'Your rating')
    assert.strictEqual(rating.value, 2)
    assert.deepEqual(rating.options, [1, 2, 3, 4, 5])

    await rating.select(4)
    assert.strictEqual(scene.state['stars'], 4)
    assert.strictEqual(scene.state['rated'], true)
    assert.strictEqual(rating.value, 4)
    await a11yAudit()
  })

  test('a read-only rating shows the value', async function (assert) {
    await renderSpec({
      root: { type: 'Rating', props: { label: 'Score', value: 3, readonly: true, size: 'sm' } },
    })
    const rating = new RatingHarness('root')

    assert.true(rating.isReadonly)
    assert.strictEqual(rating.value, 3)
    await a11yAudit()
  })

  test('with no binding and no value, it keeps its own value', async function (assert) {
    await renderSpec({ root: { type: 'Rating', props: { label: 'Score' } } })
    const rating = new RatingHarness('root')

    await rating.select(3)
    assert.strictEqual(rating.value, 3)
  })
})
