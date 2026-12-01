import { module, test } from 'qunit'
import { Star } from 'lucide'
import { createJoineryCatalog, iconNames, resolveIcon } from '@ember-marquetry/joinery'

module('Unit | joinery | icons', function () {
  test('the map has curated names only', function (assert) {
    assert.true(iconNames().includes('check'))
    assert.true(iconNames().includes('arrow-right'))
    assert.ok(resolveIcon('check'), 'a known name gives an icon')
    assert.strictEqual(resolveIcon('not-an-icon'), undefined)
    assert.strictEqual(resolveIcon('constructor'), undefined, 'an inherited key is not an icon')
    assert.strictEqual(resolveIcon('__proto__'), undefined)
    assert.true(iconNames().length < 120, 'the map does not have all of lucide')
  })

  test('the default catalog refuses a name that is not in the map', function (assert) {
    const catalog = createJoineryCatalog()
    assert.true(catalog.validateProps('Icon', { name: 'check', label: 'Done' }).ok)
    assert.false(catalog.validateProps('Icon', { name: 'not-an-icon' }).ok)
  })

  test('the icons option adds names', function (assert) {
    assert.false(createJoineryCatalog().validateProps('Icon', { name: 'brand-star' }).ok)
    const catalog = createJoineryCatalog({ icons: { 'brand-star': Star } })
    assert.true(catalog.validateProps('Icon', { name: 'brand-star' }).ok)
    assert.true(catalog.validateProps('Icon', { name: 'check' }).ok, 'the curated names stay')
    assert.strictEqual(resolveIcon('brand-star'), Star)
  })
})
