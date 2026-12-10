import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { render, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import Component from '@glimmer/component'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { z } from 'zod'
import { defineCatalog, type PropsOf, type Spec } from '@ember-marquetry/core'
import {
  defineRegistry,
  Render,
  type MarquetryComponentSignature,
  type MarquetryError,
} from '@ember-marquetry/ember'
import { RenderHarness } from '@ember-marquetry/test-support'

const catalog = defineCatalog({
  components: {
    Note: {
      description: 'A note that reports its problem.',
      props: z.strictObject({ text: z.string(), problem: z.string().optional() }),
    },
  },
})

class Note extends Component<MarquetryComponentSignature<PropsOf<typeof catalog, 'Note'>>> {
  get text(): string {
    const { problem, text } = this.args.props
    if (problem) this.args.report(problem, [{ code: 'invalid-props', path: ['x'], message: 'X' }])
    return text
  }

  <template>
    <p ...attributes>{{this.text}}</p>
  </template>
}

const registry = defineRegistry(catalog, { Note })

class Box {
  @tracked spec: Spec
  errors: MarquetryError[] = []

  constructor(spec: Spec) {
    this.spec = spec
  }

  onError = (error: MarquetryError) => void this.errors.push(error)
}

module('Integration | Render | @report', function (hooks) {
  setupRenderingTest(hooks)

  test('a component reports a problem to @onError, one time for each message', async function (assert) {
    const note = (problem: string) => ({
      root: 'note',
      elements: { note: { type: 'Note', props: { text: 'Hi', problem } } },
      state: {},
    })
    const box = new Box(note('The first problem'))
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onError={{box.onError}}
        />
      </template>,
    )

    // The component still renders.
    await new RenderHarness().text('note').should.equal('Hi')
    assert.deepEqual(
      box.errors.map(error => [error.code, error.elementId, error.message]),
      [['component-error', 'note', 'The first problem']],
    )
    assert.deepEqual(box.errors[0]!.issues, [{ code: 'invalid-props', path: ['x'], message: 'X' }])

    box.spec = { ...box.spec }
    await settled()
    assert.strictEqual(box.errors.length, 1, 'the same message is not reported again')

    box.spec = note('The second problem')
    await settled()
    assert.deepEqual(
      box.errors.map(error => error.message),
      ['The first problem', 'The second problem'],
    )
    await a11yAudit()
  })
})
