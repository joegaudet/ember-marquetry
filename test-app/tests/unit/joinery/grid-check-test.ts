import { module, test } from 'qunit'
import type { Spec } from '@ember-marquetry/core'
import { repairGridAreas, validateGridAreas } from '@ember-marquetry/joinery'

const spec: Spec = {
  root: 'grid',
  elements: {
    grid: {
      type: 'GridAreas',
      props: { areas: { base: [['main']], lg: [['side', 'main']] } },
      children: ['a', 'b', 'c'],
    },
    a: { type: 'GridArea', props: { area: 'main' } },
    b: { type: 'GridArea', props: { area: 'side' } },
    c: { type: 'GridArea', props: { area: 'footer' } },
  },
  state: {},
}

module('Unit | joinery | grid areas check', function () {
  test('it reports a child that names an area of no breakpoint', function (assert) {
    const issues = validateGridAreas(spec)
    assert.strictEqual(issues.length, 1)
    assert.strictEqual(issues[0]?.elementId, 'grid')
    assert.strictEqual(issues[0]?.child, 'c')
    assert.strictEqual(issues[0]?.area, 'footer')
  })

  test('repair removes the child and keeps the input', function (assert) {
    const { spec: repaired, removed } = repairGridAreas(spec)
    assert.deepEqual(repaired.elements['grid']?.children, ['a', 'b'])
    assert.deepEqual(spec.elements['grid']?.children, ['a', 'b', 'c'])
    assert.strictEqual(removed.length, 1)
    assert.deepEqual(validateGridAreas(repaired), [])
    assert.strictEqual(repairGridAreas(repaired).spec, repaired, 'a valid spec stays the same')
  })

  test('it does not check areas that are an expression or not valid', function (assert) {
    const bound: Spec = {
      ...spec,
      elements: {
        ...spec.elements,
        grid: { ...spec.elements['grid']!, props: { areas: { $state: '/areas' } } },
      },
    }
    assert.deepEqual(validateGridAreas(bound), [])
  })
})
