import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { getRootElement, render, settled } from '@ember/test-helpers'
import { ComponentHarness } from '@harnessed-ts/core'
import { dom } from '@harnessed-ts/dom'
import { userEvent } from '@testing-library/user-event'
import { Render } from '@ember-marquetry/ember'
import { ConfirmHarness, Harness, RenderHarness } from '@ember-marquetry/test-support'
import { catalog, makeSpec } from '../fixtures/catalog'
import { registry } from '../fixtures/registry.gts'

const spec = makeSpec(
  'main',
  {
    main: { type: 'Stack', children: ['hello', 'bye', 'remove'] },
    hello: { type: 'Text', props: { text: 'Hello' } },
    bye: { type: 'Text', props: { text: ' Bye ' } },
    remove: {
      type: 'Button',
      props: { label: 'Remove' },
      on: { press: { action: 'remove', params: { id: 1 } } },
    },
  },
  {},
)
const actions = { remove: () => undefined }

module('Integration | test-support on Harnessed', function (hooks) {
  setupRenderingTest(hooks)

  hooks.beforeEach(async function () {
    await render(
      <template>
        <Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} @actions={{actions}} />
      </template>,
    )
  })

  test('the harnesses are Harnessed component harnesses, with the old API', function (assert) {
    const harness = new RenderHarness()
    assert.true(harness instanceof ComponentHarness)
    assert.true(new ConfirmHarness() instanceof ComponentHarness)
    assert.true(harness.has('hello'))
    assert.deepEqual(harness.fallbacks, [])
    assert.strictEqual(harness.scope, getRootElement())
  })

  test('read() gives each getter and each method a should', async function () {
    const harness = new RenderHarness()
    await harness.read('fallbacks').should.eql([])
    await harness.read('skeletons').should.eql([])
    await harness.read('has', 'hello').should.be.true()
    await harness.read('has', 'nothing').should.be.false()
    await harness.read('isConfirmOpen').should.be.false()
  })

  test('text() and texts() read the text of a spec element', async function (assert) {
    const harness = new RenderHarness()
    await assert.rejects(harness.text('hello').should.equal('Bye'), /Hello/, 'a should fails')
    await harness.text('hello').should.equal('Hello')
    await harness.text('bye').should.equal('Bye')
    await harness.texts('hello').should.eql(['Hello'])
    await harness.isDisabled('remove').should.be.false()
  })

  test('the confirm dialog asserts absent through its host', async function () {
    const harness = new RenderHarness()
    await harness.confirmDialog.should.be.absent()
    await harness.press('remove')
    await harness.confirmDialog.should.not.be.absent()
    await harness.confirmDialog.read('title').should.equal('Delete the item?')
    await harness.cancel()
    await new ConfirmHarness().should.be.absent()
  })

  test('a subclass without a host of its own still constructs', async function (assert) {
    class Mine extends Harness {
      get count2(): number {
        return this.scope.querySelectorAll('[data-test-mq-element]').length
      }
    }
    const mine = new Mine()
    assert.true(mine instanceof ComponentHarness)
    await mine.read('count2').should.equal(4)
  })

  test('an env from Jig scopes the harness to its container', async function () {
    const container = getRootElement() as HTMLElement
    const harness = new RenderHarness(
      dom({ user: userEvent.setup(), container, afterAction: () => settled() }),
    )
    await harness.text('hello').should.equal('Hello')
    // The actions click as a user does, through the env.
    await harness.press('remove')
    await harness.confirmDialog.read('title').should.equal('Delete the item?')
    await harness.cancel()
    await harness.confirmDialog.should.be.absent()
    await new RenderHarness({ within: container }).text('hello').should.equal('Hello')
  })
})
