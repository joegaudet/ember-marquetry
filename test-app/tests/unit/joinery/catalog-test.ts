import { module, test } from 'qunit'
import { catalog, createJoineryCatalog, registry } from '@ember-marquetry/joinery'
import { a2uiCatalog, createA2uiCatalog } from '@ember-marquetry/joinery/a2ui'

const names = Object.keys(catalog.components) as (keyof typeof catalog.components)[]

module('Unit | joinery | catalog', function () {
  test('each component has a description and a registry component', function (assert) {
    assert.true(names.length > 0)
    for (const name of names) {
      const description = catalog.components[name].description
      assert.true(description.length >= 10, `${name} has a description`)
      assert.true(description.endsWith('.'), `the description of ${name} is a sentence`)
      assert.ok(registry[name], `${name} has a registry component`)
    }
    assert.deepEqual(Object.keys(registry).sort(), [...names].sort())
  })

  test('each schema is strict: repair removes a prop that the schema does not have', function (assert) {
    for (const name of names) {
      const valid = catalog.repairProps(name, {})
      const result = catalog.repairProps(name, { ...valid.props, mqUnknownProp: 'x' })
      assert.deepEqual(
        result.repairs.filter(repair => repair.prop === 'mqUnknownProp'),
        [{ kind: 'removed-prop', prop: 'mqUnknownProp', from: 'x' }],
        `${name} refuses an unknown prop`,
      )
    }
  })

  test('the prompt and the JSON Schema build', function (assert) {
    const prompt = catalog.prompt()
    for (const name of names)
      assert.true(prompt.includes(`### ${name}\n`), `${name} is in the prompt`)
    assert.true(prompt.includes('"additionalProperties":false'), 'the prompt has the schemas')
    assert.strictEqual(typeof catalog.jsonSchema()['properties'], 'object')

    const subset = catalog.pick([
      'Stack',
      'Grid',
      'Text',
      'Heading',
      'Card',
      'Table',
      'Button',
      'Input',
    ])
    const short = subset.prompt()
    assert.true(short.length < prompt.length / 2, 'a subset gives a much shorter prompt')
    // The report of the package reads these numbers from the test output.
    console.log(`joinery prompt length: full ${prompt.length}, subset ${short.length}`)
    assert.step(`components: ${names.length}`)
    assert.verifySteps([`components: ${names.length}`])
  })

  test('createJoineryCatalog makes a new catalog with the same components', function (assert) {
    const other = createJoineryCatalog({ urls: { hosts: ['example.com'] } })
    assert.deepEqual(Object.keys(other.components), names)
    assert.false(other.validateProps('Link', { text: 'a', href: 'https://evil.test' }).ok)
    assert.true(catalog.validateProps('Link', { text: 'a', href: 'https://evil.test' }).ok)
  })

  test('a URL that the browser loads by itself is relative, unless urls.mediaHosts lists it', function (assert) {
    const image = { src: 'https://cdn.example.com/a.png', alt: '' }
    const attachment = { title: 'a.png', image: 'https://cdn.example.com/a.png' }
    assert.false(catalog.validateProps('Image', image).ok)
    assert.false(catalog.validateProps('Attachment', attachment).ok)
    assert.false(a2uiCatalog.validateProps('Video', { url: 'https://cdn.example.com/a.mp4' }).ok)
    assert.false(a2uiCatalog.validateProps('Image', { url: 'https://cdn.example.com/a.png' }).ok)
    assert.false(
      a2uiCatalog.validateProps('AudioPlayer', { url: 'https://cdn.example.com/a.mp3' }).ok,
    )
    assert.true(a2uiCatalog.validateProps('Video', { url: '/a.mp4' }).ok)

    const urls = { mediaHosts: ['cdn.example.com'] }
    assert.true(createJoineryCatalog({ urls }).validateProps('Image', image).ok)
    assert.true(createJoineryCatalog({ urls }).validateProps('Attachment', attachment).ok)
    assert.true(
      createA2uiCatalog({ urls }).validateProps('Video', { url: 'https://cdn.example.com/a.mp4' })
        .ok,
    )
  })
})
