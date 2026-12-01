import { module, test } from 'qunit'
import { z } from 'zod'
import { cascade, responsive, responsiveVars } from '@ember-marquetry/joinery'

module('Unit | joinery | responsive values', function () {
  test('the schema accepts a value or a value for each breakpoint', function (assert) {
    const schema = responsive(z.number().int().min(1).max(12))
    assert.true(schema.safeParse(3).success)
    assert.true(schema.safeParse({ base: 1, md: 2, xl: 4 }).success)
    assert.true(schema.safeParse({}).success)
    assert.false(schema.safeParse(13).success)
    assert.false(schema.safeParse({ base: 1, xxl: 2 }).success, 'an unknown breakpoint')
    assert.false(schema.safeParse({ md: 'two' }).success)
    assert.false(schema.safeParse('3').success)
  })

  test('cascade fills each breakpoint from the smaller one', function (assert) {
    assert.deepEqual(cascade(2, 1), { base: 2, sm: 2, md: 2, lg: 2, xl: 2 })
    assert.deepEqual(cascade(undefined, 1), { base: 1, sm: 1, md: 1, lg: 1, xl: 1 })
    assert.deepEqual(cascade({ md: 3 }, 1), { base: 1, sm: 1, md: 3, lg: 3, xl: 3 })
    assert.deepEqual(cascade({ base: 2, lg: 4 }, 1), { base: 2, sm: 2, md: 2, lg: 4, xl: 4 })
  })

  test('responsiveVars writes one custom property for each breakpoint', function (assert) {
    assert.deepEqual(
      responsiveVars('gap', { base: 2, md: 4 }, 0, n => `${n}px`),
      {
        '--mq-gap-base': '2px',
        '--mq-gap-sm': '2px',
        '--mq-gap-md': '4px',
        '--mq-gap-lg': '4px',
        '--mq-gap-xl': '4px',
      },
    )
  })
})
