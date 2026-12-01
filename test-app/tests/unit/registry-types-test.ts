import { module, test } from 'qunit'
import templateOnly from '@ember/component/template-only'
import { defineCatalog } from '@ember-marquetry/core'
import {
  defineRegistry,
  mergeRegistries,
  type MarquetryComponentSignature,
} from '@ember-marquetry/ember'
import { z } from 'zod'

const catalog = defineCatalog({
  components: {
    A: { description: 'A', props: z.object({ text: z.string() }) },
    B: { description: 'B', props: z.object({}) },
  },
})
const A = templateOnly<MarquetryComponentSignature<{ text: string }>>()
const B = templateOnly<MarquetryComponentSignature<Record<string, never>>>()
const Wrong = templateOnly<MarquetryComponentSignature<{ count: number }>>()

module('Unit | registry', function () {
  test('defineRegistry maps each catalog name to its component', function (assert) {
    const registry = defineRegistry(catalog, { A, B })
    assert.strictEqual(registry.A, A)
    assert.strictEqual(registry.B, B)
  })

  test('the types refuse a missing name, an unknown name and wrong props', function (assert) {
    // @ts-expect-error `B` is not there.
    defineRegistry(catalog, { A })
    // @ts-expect-error `C` is not in the catalog.
    defineRegistry(catalog, { A, B, C: B })
    // @ts-expect-error The props of `Wrong` are not the props of `A`.
    defineRegistry(catalog, { A: Wrong, B })
    assert.true(true, 'ember-tsc checks the lines above')
  })

  test('mergeRegistries: the last registry wins', function (assert) {
    const first = defineRegistry(catalog, { A, B })
    const second = defineRegistry(catalog.pick(['A']), { A: B as unknown as typeof A })
    const merged = mergeRegistries(first, second)
    assert.strictEqual(merged['A'], B)
    assert.strictEqual(merged['B'], B)
  })
})
