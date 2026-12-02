import { module, test } from 'qunit'
import { catalogExamples, GROUPS, guideCatalog, propsOf, typeOf } from 'docs-app/guide-catalog'
import { pageName } from 'docs-app/page-name'

/** The generated pages of the Components section (catalog-pages.mjs), without the overview. */
const PAGES = Object.keys(import.meta.glob('../../app/templates/components/*.md'))
  .map(path => path.slice('../../app/templates/components/'.length))
  .filter(file => file !== 'index.md')
  .sort()

/**
 * The Components section comes from the catalog: each component has an example spec and a
 * page, and each example is a valid spec of the catalog. A new catalog component fails here
 * until it has its example in app/catalog-examples.json.
 */
module('Unit | catalog examples', function () {
  test('each catalog component has an example, and each example a component', function (assert) {
    assert.deepEqual(
      Object.keys(catalogExamples).sort(),
      Object.keys(guideCatalog.components).sort(),
    )
  })

  test('each component has its page', function (assert) {
    assert.deepEqual(
      PAGES,
      Object.keys(catalogExamples)
        .map(name => `${pageName(name)}.md`)
        .sort(),
    )
  })

  test('each example is a valid spec, in a group of the README', function (assert) {
    for (const [name, example] of Object.entries(catalogExamples)) {
      assert.deepEqual(guideCatalog.validate(example.spec), [], `${name} is valid`)
      assert.true(GROUPS.includes(example.group), `${name} is in a group`)
      const types = Object.values(example.spec.elements).map(element => element.type)
      assert.true(types.includes(name), `the example of ${name} uses it`)
    }
  })

  test('the props come from the JSON Schema of the catalog', function (assert) {
    const props = propsOf(guideCatalog.jsonSchema(), 'Button')
    const label = props.find(prop => prop.name === 'label')!
    assert.deepEqual([label.type, label.required], ['string', true])
    assert.true(label.description.length > 0, 'the description of the schema')
    const variant = props.find(prop => prop.name === 'variant')!
    assert.false(variant.required)
    assert.true(variant.type.includes('"destructive"'), variant.type)
  })

  test('a short text for each kind of JSON Schema', function (assert) {
    assert.strictEqual(typeOf({ type: 'string' }), 'string')
    assert.strictEqual(typeOf({ type: 'integer' }), 'number')
    assert.strictEqual(typeOf({ enum: ['sm', 'lg'] }), '"sm" | "lg"')
    assert.strictEqual(typeOf({ const: 1 }), '1')
    assert.strictEqual(typeOf({ type: 'array', items: { type: 'string' } }), 'string[]')
    assert.strictEqual(
      typeOf({ type: 'array', items: { anyOf: [{ type: 'string' }, { type: 'number' }] } }),
      '(string | number)[]',
    )
    assert.strictEqual(
      typeOf({ type: 'object', properties: { value: {}, label: {} } }),
      '{ value, label }',
    )
    assert.strictEqual(
      typeOf({ type: 'object', additionalProperties: { type: 'number' } }),
      'Record<string, number>',
    )
    assert.strictEqual(typeOf(undefined), 'unknown')
  })
})
