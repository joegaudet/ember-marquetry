import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { render, rerender } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { TOC } from '@ember/component/template-only'
import { defineCatalog, type Spec } from '@ember-marquetry/core'
import {
  defineRegistry,
  Render,
  type MarquetryComponentSignature,
  type MarquetryError,
} from '@ember-marquetry/ember'
import { RenderHarness } from '@ember-marquetry/test-support'
import { z } from 'zod'

const catalog = defineCatalog({
  components: {
    Pick: {
      description: 'Shows one of its children.',
      props: z.strictObject({ show: z.string() }),
      children: true,
    },
    Text: { description: 'Text.', props: z.strictObject({ text: z.string() }) },
  },
})

const Pick: TOC<MarquetryComponentSignature<{ show: string }>> = <template>
  <div ...attributes><@child @id={{@props.show}} /></div>
</template>

const Text: TOC<MarquetryComponentSignature<{ text: string }>> = <template>
  <p ...attributes>{{@props.text}}</p>
</template>

const registry = defineRegistry(catalog, { Pick, Text })

class Box {
  @tracked spec: Spec
  errors: MarquetryError[] = []
  constructor(spec: Spec) {
    this.spec = spec
  }
  onError = (error: MarquetryError) => void this.errors.push(error)
}

const specFor = (show: string): Spec => ({
  root: 'pick',
  elements: {
    pick: { type: 'Pick', props: { show }, children: ['a', 'b'] },
    a: { type: 'Text', props: { text: 'First' } },
    b: { type: 'Text', props: { text: 'Second' } },
    c: { type: 'Text', props: { text: 'Not a child' } },
  },
  state: {},
})

module('Integration | Render | @child', function (hooks) {
  setupRenderingTest(hooks)

  test('a component renders one of its children by id', async function (assert) {
    const box = new Box(specFor('b'))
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
    const harness = new RenderHarness()

    assert.dom(harness.find('pick')).hasText('Second')
    assert.false(harness.has('a'))

    box.spec = specFor('a')
    await rerender()
    assert.dom(harness.find('pick')).hasText('First')
    await a11yAudit()
  })

  test('an id that is not a child of the element renders nothing', async function (assert) {
    const box = new Box(specFor('c'))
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
    const harness = new RenderHarness()

    assert.dom(harness.find('pick')).hasText('')
    assert.false(harness.has('c'))
    assert.deepEqual(box.errors, [])
    await a11yAudit()
  })
})
