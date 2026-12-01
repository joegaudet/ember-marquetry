import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { render, rerender, settled, waitUntil } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { Generation, Render } from '@ember-marquetry/ember'
import { FormHarness } from '@ember-formwright/test-support'
import { InputFieldHarness } from '@ember-joinery/formwright/test-support'
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'
import { catalog, registry } from './scene.ts'

const add = (id: string, value: object) => ({ op: 'add', path: `/elements/${id}`, value })

class Box {
  @tracked state: Record<string, unknown> | undefined
  onStateChange = (state: Record<string, unknown>) => {
    this.state = state
  }
}

module('Integration | formwright | a streamed form', function (hooks) {
  setupRenderingTest(hooks)

  test('a form builds field by field from a stream', async function (assert) {
    const generation = new Generation({ owner: this.owner, catalog })
    const stream = scriptedStream()
    const box = new Box()
    await render(
      <template>
        <Render
          @spec={{generation.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @streaming={{generation.isStreaming}}
          @onStateChange={{box.onStateChange}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    generation.run(stream)
    stream.push({ op: 'add', path: '/root', value: 'signup' })
    stream.push({ op: 'add', path: '/state', value: { signup: { email: '', name: '' } } })
    stream.push(
      add('signup', {
        type: 'Form',
        props: { name: 'signup', submitLabel: 'Sign up', model: { $bind: '/signup' } },
        children: ['email', 'name'],
      }),
    )
    await waitUntil(() => harness.has('signup'))
    await rerender()
    assert.deepEqual(harness.skeletons, ['email', 'name'])
    await a11yAudit()

    stream.push(
      add('email', {
        type: 'Field',
        props: { for: 'email', label: 'Email', required: true, format: 'email' },
      }),
    )
    await waitUntil(() => harness.has('email'))
    const form = new FormHarness('signup')
    assert.strictEqual(form.field('email', InputFieldHarness).label, 'Email')
    assert.deepEqual(harness.skeletons, ['name'])

    stream.push(add('name', { type: 'Field', props: { for: 'name', label: 'Name', minLength: 2 } }))
    stream.end()
    await settled()
    assert.deepEqual(harness.skeletons, [])
    assert.deepEqual(harness.fallbacks, [])

    await form.submit()
    assert.deepEqual(form.field('email', InputFieldHarness).errors, ['This is required'])

    await form.field('email', InputFieldHarness).fillIn('ada@example.com')
    await form.field('name', InputFieldHarness).fillIn('Ada')
    await form.submit()
    assert.deepEqual(box.state?.['signup'], { email: 'ada@example.com', name: 'Ada' })
    await a11yAudit()
  })
})
